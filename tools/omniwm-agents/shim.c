#ifndef _WIN32
#define _GNU_SOURCE
#define _DEFAULT_SOURCE
#endif

#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#ifdef __APPLE__
#include <libproc.h>
#include <sys/sysctl.h>
#endif

typedef struct {
    uint8_t *data;
    size_t len;
    size_t cap;
} OaBuf;

static int buf_reserve(OaBuf *b, size_t extra) {
    if (b->len + extra <= b->cap) return 1;
    size_t ncap = b->cap ? b->cap * 2 : 16384;
    while (ncap < b->len + extra) ncap *= 2;
    uint8_t *nd = (uint8_t *)realloc(b->data, ncap);
    if (!nd) return 0;
    b->data = nd;
    b->cap = ncap;
    return 1;
}

static void buf_push_byte(OaBuf *b, uint8_t c) {
    if (buf_reserve(b, 1)) b->data[b->len++] = c;
}

static void buf_push_clean(OaBuf *b, const char *s, size_t n) {
    if (!buf_reserve(b, n)) return;
    size_t i = 0;
    while (i < n) {
        uint8_t c = (uint8_t)s[i];
        if (c < 0x80) {
            if (c == 0x1e || c == 0x1f || c == '\n' || c == '\r') c = ' ';
            b->data[b->len++] = c;
            i++;
        } else if ((c & 0xE0) == 0xC0 && c >= 0xC2 && i + 1 < n && ((uint8_t)s[i + 1] & 0xC0) == 0x80) {
            b->data[b->len++] = c;
            b->data[b->len++] = (uint8_t)s[i + 1];
            i += 2;
        } else if ((c & 0xF0) == 0xE0 && i + 2 < n &&
                   ((uint8_t)s[i + 1] & 0xC0) == 0x80 && ((uint8_t)s[i + 2] & 0xC0) == 0x80 &&
                   !(c == 0xE0 && (uint8_t)s[i + 1] < 0xA0) &&
                   !(c == 0xED && (uint8_t)s[i + 1] >= 0xA0)) {
            b->data[b->len++] = c;
            b->data[b->len++] = (uint8_t)s[i + 1];
            b->data[b->len++] = (uint8_t)s[i + 2];
            i += 3;
        } else if ((c & 0xF8) == 0xF0 && c <= 0xF4 && i + 3 < n &&
                   ((uint8_t)s[i + 1] & 0xC0) == 0x80 && ((uint8_t)s[i + 2] & 0xC0) == 0x80 &&
                   ((uint8_t)s[i + 3] & 0xC0) == 0x80 &&
                   !(c == 0xF0 && (uint8_t)s[i + 1] < 0x90) &&
                   !(c == 0xF4 && (uint8_t)s[i + 1] >= 0x90)) {
            b->data[b->len++] = c;
            b->data[b->len++] = (uint8_t)s[i + 1];
            b->data[b->len++] = (uint8_t)s[i + 2];
            b->data[b->len++] = (uint8_t)s[i + 3];
            i += 4;
        } else {
            b->data[b->len++] = '?';
            i++;
        }
    }
}

static void buf_push_i64(OaBuf *b, int64_t v) {
    char tmp[32];
    int n = snprintf(tmp, sizeof(tmp), "%lld", (long long)v);
    if (n > 0) buf_push_clean(b, tmp, (size_t)n);
}

int32_t oa_is_linux(void) {
#ifdef __linux__
    return 1;
#else
    return 0;
#endif
}

int64_t oa_clk_tck(void) {
    long v = sysconf(_SC_CLK_TCK);
    return (v > 0) ? (int64_t)v : 100;
}

int32_t oa_touch(const uint8_t *path, int32_t len) {
    if (!path || len <= 0 || len > 4095) return -1;
    char buf[4096];
    memcpy(buf, path, (size_t)len);
    buf[len] = '\0';
    int fd = open(buf, O_CREAT | O_WRONLY, 0644);
    if (fd < 0) return -1;
    close(fd);
    if (utimensat(AT_FDCWD, buf, NULL, 0) != 0) return -1;
    return 0;
}

int32_t oa_setenv_path(const uint8_t *val, int32_t len) {
    if (!val || len < 0) return -1;
    char *buf = (char *)malloc((size_t)len + 1);
    if (!buf) return -1;
    if (len > 0) memcpy(buf, val, (size_t)len);
    buf[len] = '\0';
    int rc = setenv("PATH", buf, 1);
    free(buf);
    return rc;
}

#ifdef __APPLE__
static int get_mac_argv(pid_t pid, char *raw, size_t raw_cap,
                        char *arg0, size_t arg0_cap,
                        char *cmd, size_t cmd_cap) {
    arg0[0] = '\0';
    cmd[0] = '\0';
    int mib[3] = { CTL_KERN, KERN_PROCARGS2, pid };
    size_t size = raw_cap;
    if (sysctl(mib, 3, raw, &size, NULL, 0) != 0 || size < sizeof(int)) {
        return 0;
    }
    int argc = 0;
    memcpy(&argc, raw, sizeof(int));
    if (argc <= 0 || argc > 4096) return 0;
    size_t pos = sizeof(int);
    while (pos < size && raw[pos] != '\0') pos++;
    while (pos < size && raw[pos] == '\0') pos++;
    size_t a0 = 0;
    size_t w = 0;
    for (int i = 0; i < argc && pos < size; i++) {
        if (i > 0 && w + 1 < cmd_cap) cmd[w++] = ' ';
        while (pos < size && raw[pos] != '\0') {
            if (i == 0 && a0 + 1 < arg0_cap) arg0[a0++] = raw[pos];
            if (w + 1 < cmd_cap) cmd[w++] = raw[pos];
            pos++;
        }
        pos++;
    }
    arg0[a0] = '\0';
    cmd[w] = '\0';
    while (a0 > 0 && (arg0[a0 - 1] == ' ' || arg0[a0 - 1] == '\t')) arg0[--a0] = '\0';
    while (w > 0 && (cmd[w - 1] == ' ' || cmd[w - 1] == '\t')) cmd[--w] = '\0';
    return 1;
}

uint64_t oa_mac_proc_scan(void) {
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0 };
    size_t klen = 0;
    if (sysctl(mib, 3, NULL, &klen, NULL, 0) != 0 || klen == 0) return 0;
    klen += klen / 4 + 4096;
    struct kinfo_proc *kprocs = (struct kinfo_proc *)malloc(klen);
    if (!kprocs) return 0;
    if (sysctl(mib, 3, kprocs, &klen, NULL, 0) != 0) {
        free(kprocs);
        return 0;
    }
    size_t count = klen / sizeof(struct kinfo_proc);

    int argmax = 0;
    int mib_max[2] = { CTL_KERN, KERN_ARGMAX };
    size_t am_sz = sizeof(argmax);
    if (sysctl(mib_max, 2, &argmax, &am_sz, NULL, 0) != 0 || argmax < 65536) {
        argmax = 1048576;
    }
    char *raw = (char *)malloc((size_t)argmax);
    char *arg0 = (char *)malloc(2048);
    char *cmd = (char *)malloc(4096);
    char *pathbuf = (char *)malloc(PROC_PIDPATHINFO_MAXSIZE);
    OaBuf *out = (OaBuf *)calloc(1, sizeof(OaBuf));
    if (!raw || !arg0 || !cmd || !pathbuf || !out) {
        free(kprocs);
        free(raw);
        free(arg0);
        free(cmd);
        free(pathbuf);
        free(out);
        return 0;
    }

    time_t now = time(NULL);
    for (size_t i = 0; i < count; i++) {
        pid_t pid = kprocs[i].kp_proc.p_pid;
        if (pid <= 0) continue;
        pid_t ppid = kprocs[i].kp_eproc.e_ppid;

        arg0[0] = '\0';
        cmd[0] = '\0';
        get_mac_argv(pid, raw, (size_t)argmax, arg0, 2048, cmd, 4096);

        const char *comm_src = arg0;
        if (!comm_src[0]) {
            pathbuf[0] = '\0';
            if (proc_pidpath(pid, pathbuf, PROC_PIDPATHINFO_MAXSIZE) > 0 && pathbuf[0]) {
                comm_src = pathbuf;
                if (!cmd[0]) {
                    strncpy(cmd, pathbuf, 4095);
                    cmd[4095] = '\0';
                }
            } else {
                comm_src = kprocs[i].kp_proc.p_comm;
            }
        }
        const char *slash = strrchr(comm_src, '/');
        const char *base = (slash && slash[1]) ? (slash + 1) : comm_src;

        int64_t alive = (int64_t)now - (int64_t)kprocs[i].kp_proc.p_starttime.tv_sec;
        if (alive < 0) alive = 0;

        buf_push_i64(out, (int64_t)pid);
        buf_push_byte(out, 0x1f);
        buf_push_i64(out, (int64_t)ppid);
        buf_push_byte(out, 0x1f);
        buf_push_i64(out, alive);
        buf_push_byte(out, 0x1f);
        buf_push_clean(out, base, strlen(base));
        buf_push_byte(out, 0x1f);
        buf_push_clean(out, cmd, strlen(cmd));
        buf_push_byte(out, 0x1e);
    }

    free(kprocs);
    free(raw);
    free(arg0);
    free(cmd);
    free(pathbuf);
    return (uint64_t)(uintptr_t)out;
}

int32_t oa_mac_proc_cwd(int32_t pid, uint8_t *out, int32_t cap) {
    if (pid <= 0 || !out || cap <= 0) return 0;
    struct proc_vnodepathinfo vpi;
    if (proc_pidinfo((pid_t)pid, PROC_PIDVNODEPATHINFO, 0, &vpi, sizeof(vpi)) <= 0) {
        return 0;
    }
    size_t n = strnlen(vpi.pvi_cdir.vip_path, MAXPATHLEN);
    if ((int32_t)n > cap) n = (size_t)cap;
    if (n > 0) memcpy(out, vpi.pvi_cdir.vip_path, n);
    return (int32_t)n;
}
#else
uint64_t oa_mac_proc_scan(void) { return 0; }
int32_t oa_mac_proc_cwd(int32_t pid, uint8_t *out, int32_t cap) {
    (void)pid; (void)out; (void)cap;
    return 0;
}
#endif

int64_t oa_buf_len(uint64_t h) {
    if (!h) return 0;
    OaBuf *b = (OaBuf *)(uintptr_t)h;
    return (int64_t)b->len;
}

int64_t oa_buf_copy(uint64_t h, uint8_t *dst, int64_t cap) {
    if (!h || !dst || cap <= 0) return 0;
    OaBuf *b = (OaBuf *)(uintptr_t)h;
    size_t n = b->len;
    if ((int64_t)n > cap) n = (size_t)cap;
    if (n > 0) memcpy(dst, b->data, n);
    return (int64_t)n;
}

void oa_buf_free(uint64_t h) {
    if (!h) return;
    OaBuf *b = (OaBuf *)(uintptr_t)h;
    free(b->data);
    free(b);
}
