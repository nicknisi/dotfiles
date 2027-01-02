#ifndef _WIN32
#define _GNU_SOURCE
#define _DEFAULT_SOURCE
#endif

#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static char *dup_cstr(const uint8_t *s, int32_t len) {
    if (len < 0) return NULL;
    char *p = (char *)malloc((size_t)len + 1);
    if (!p) return NULL;
    if (len > 0 && s) memcpy(p, s, (size_t)len);
    p[len] = '\0';
    return p;
}

uint32_t sl_getuid(void) {
    return (uint32_t)getuid();
}

int32_t sl_is_owned_dir_nofollow(const uint8_t *path, int32_t len) {
    char *p = dup_cstr(path, len);
    if (!p) return 0;
    struct stat st;
    int ok = (lstat(p, &st) == 0) && S_ISDIR(st.st_mode) && !S_ISLNK(st.st_mode) && (st.st_uid == getuid());
    free(p);
    return ok ? 1 : 0;
}

int32_t sl_is_owned_file_nofollow(const uint8_t *path, int32_t len) {
    char *p = dup_cstr(path, len);
    if (!p) return 0;
    struct stat st;
    int ok = (lstat(p, &st) == 0) && S_ISREG(st.st_mode) && !S_ISLNK(st.st_mode) && (st.st_uid == getuid());
    free(p);
    return ok ? 1 : 0;
}

int32_t sl_is_file_follow(const uint8_t *path, int32_t len) {
    char *p = dup_cstr(path, len);
    if (!p) return 0;
    struct stat st;
    int ok = (stat(p, &st) == 0) && S_ISREG(st.st_mode);
    free(p);
    return ok ? 1 : 0;
}

int32_t sl_is_symlink(const uint8_t *path, int32_t len) {
    char *p = dup_cstr(path, len);
    if (!p) return 0;
    struct stat st;
    int ok = (lstat(p, &st) == 0) && S_ISLNK(st.st_mode);
    free(p);
    return ok ? 1 : 0;
}

int32_t sl_touch_nofollow(const uint8_t *path, int32_t len) {
    char *p = dup_cstr(path, len);
    if (!p) return -1;
    int fd = open(p, O_CREAT | O_WRONLY | O_NOFOLLOW, 0600);
    free(p);
    if (fd < 0) return -1;
    close(fd);
    return 0;
}

int32_t sl_find_in_path(const uint8_t *exe, int32_t len) {
    char *name = dup_cstr(exe, len);
    if (!name || !name[0]) { free(name); return 0; }
    if (strchr(name, '/')) {
        int ok = access(name, X_OK) == 0 ? 1 : 0;
        free(name);
        return ok;
    }
    const char *path = getenv("PATH");
    if (!path) { free(name); return 0; }
    char *copy = strdup(path);
    if (!copy) { free(name); return 0; }
    int found = 0;
    char *save = NULL;
    for (char *dir = strtok_r(copy, ":", &save); dir; dir = strtok_r(NULL, ":", &save)) {
        char full[4096];
        int n = snprintf(full, sizeof(full), "%s/%s", dir, name);
        if (n > 0 && n < (int)sizeof(full) && access(full, X_OK) == 0) {
            found = 1;
            break;
        }
    }
    free(copy);
    free(name);
    return found;
}

int32_t sl_is_alive(int32_t pid) {
    if (pid <= 0) return 0;
    int st = 0;
    pid_t w = waitpid((pid_t)pid, &st, WNOHANG);
    if (w == (pid_t)pid) {
        return 0;
    }
    if (kill((pid_t)pid, 0) == 0) return 1;
    return errno == EPERM ? 1 : 0;
}

int32_t sl_kill(int32_t pid, int32_t sig) {
    if (pid <= 0) return -1;
    return kill((pid_t)pid, sig);
}

void sl_setenv(const uint8_t *k, int32_t klen, const uint8_t *v, int32_t vlen) {
    char *ks = dup_cstr(k, klen);
    char *vs = dup_cstr(v, vlen);
    if (ks && vs) setenv(ks, vs, 1);
    free(ks);
    free(vs);
}

static char **unpack_argv(const uint8_t *packed, int32_t packed_len) {
    size_t count = 0;
    if (packed && packed_len > 0) {
        for (int32_t i = 0; i < packed_len; i++) {
            if (packed[i] == 0) count++;
        }
    }
    char **argv = (char **)calloc(count + 2, sizeof(char *));
    if (!argv) return NULL;
    size_t idx = 0;
    if (packed && packed_len > 0) {
        int32_t start = 0;
        for (int32_t i = 0; i < packed_len; i++) {
            if (packed[i] == 0) {
                argv[idx++] = dup_cstr(packed + start, i - start);
                start = i + 1;
            }
        }
        if (start < packed_len) {
            argv[idx++] = dup_cstr(packed + start, packed_len - start);
        }
    }
    argv[idx] = NULL;
    return argv;
}

static void free_argv(char **argv) {
    if (!argv) return;
    for (size_t i = 0; argv[i]; i++) free(argv[i]);
    free(argv);
}

int32_t sl_exec_cmd(const uint8_t *packed_argv, int32_t packed_len) {
    char **argv = unpack_argv(packed_argv, packed_len);
    if (!argv || !argv[0]) {
        free_argv(argv);
        return 127;
    }
    execvp(argv[0], argv);
    free_argv(argv);
    return 127;
}

int32_t sl_spawn_detached(const uint8_t *packed_argv, int32_t packed_len,
                          const uint8_t *log_path, int32_t log_len,
                          const uint8_t *env_k, int32_t env_klen,
                          const uint8_t *env_v, int32_t env_vlen) {
    char **argv = unpack_argv(packed_argv, packed_len);
    if (!argv || !argv[0]) {
        free_argv(argv);
        return -1;
    }
    char *lpath = dup_cstr(log_path, log_len);
    char *ek = (env_klen > 0) ? dup_cstr(env_k, env_klen) : NULL;
    char *ev = (env_klen > 0) ? dup_cstr(env_v, env_vlen) : NULL;

    pid_t pid = fork();
    if (pid < 0) {
        free_argv(argv);
        free(lpath);
        free(ek);
        free(ev);
        return -1;
    }
    if (pid == 0) {
        setsid();
        int devnull = open("/dev/null", O_RDONLY);
        if (devnull >= 0) {
            dup2(devnull, STDIN_FILENO);
            if (devnull > 2) close(devnull);
        }
        const char *lp = (lpath && lpath[0]) ? lpath : "/dev/null";
        int logfd = open(lp, O_CREAT | O_WRONLY | O_APPEND, 0644);
        if (logfd >= 0) {
            dup2(logfd, STDOUT_FILENO);
            dup2(logfd, STDERR_FILENO);
            if (logfd > 2) close(logfd);
        }
        if (ek && ev) {
            setenv(ek, ev, 1);
        }
        execvp(argv[0], argv);
        _exit(127);
    }
    free_argv(argv);
    free(lpath);
    free(ek);
    free(ev);
    return (int32_t)pid;
}
