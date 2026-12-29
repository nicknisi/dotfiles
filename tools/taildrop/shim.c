#ifndef _WIN32
#define _GNU_SOURCE
#define _DEFAULT_SOURCE
#endif

#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#ifdef __linux__
#include <sys/prctl.h>
#endif

static volatile sig_atomic_t g_stop = 0;
static volatile sig_atomic_t g_child_pid = 0;
static int g_lock_fd = -1;

static void close_inherited_fds(void) {
    if (g_lock_fd >= 3) {
        close(g_lock_fd);
        g_lock_fd = -1;
    }
    long max_fd = sysconf(_SC_OPEN_MAX);
    if (max_fd < 0 || max_fd > 4096) max_fd = 1024;
    for (int fd = 3; fd < (int)max_fd; fd++) {
        close(fd);
    }
}

static void signal_child(pid_t p, int sig) {
    if (p <= 0) return;
    if (killpg(p, sig) != 0 && errno == ESRCH) {
        kill(p, sig);
    }
}

static void on_stop_signal(int sig) {
    (void)sig;
    g_stop = 1;
    signal_child((pid_t)g_child_pid, SIGTERM);
    alarm(3);
}

static void on_alarm_signal(int sig) {
    (void)sig;
    signal_child((pid_t)g_child_pid, SIGKILL);
}

void td_install_signals(void) {
    struct sigaction sa_stop;
    memset(&sa_stop, 0, sizeof(sa_stop));
    sa_stop.sa_handler = on_stop_signal;
    sigemptyset(&sa_stop.sa_mask);
    sa_stop.sa_flags = 0;
    sigaction(SIGTERM, &sa_stop, NULL);
    sigaction(SIGINT, &sa_stop, NULL);

    struct sigaction sa_alrm;
    memset(&sa_alrm, 0, sizeof(sa_alrm));
    sa_alrm.sa_handler = on_alarm_signal;
    sigemptyset(&sa_alrm.sa_mask);
    sa_alrm.sa_flags = 0;
    sigaction(SIGALRM, &sa_alrm, NULL);
}

int32_t td_stopped(void) {
    return (int32_t)g_stop;
}

void td_sleep_1s(void) {
    sleep(1);
}

static char *dup_cstr(const uint8_t *s, int32_t len) {
    if (len < 0) return NULL;
    char *p = (char *)malloc((size_t)len + 1);
    if (!p) return NULL;
    if (len > 0 && s) memcpy(p, s, (size_t)len);
    p[len] = '\0';
    return p;
}

int32_t td_is_ipv6(const uint8_t *s, int32_t len) {
    char *buf = dup_cstr(s, len);
    if (!buf) return 0;
    struct in6_addr a6;
    int ok = inet_pton(AF_INET6, buf, &a6) == 1 ? 1 : 0;
    free(buf);
    return ok;
}

int32_t td_errno_msg(int32_t errnum, uint8_t *dst, int32_t cap) {
    const char *m = strerror(errnum);
    if (!m || !dst || cap <= 0) return 0;
    size_t n = strlen(m);
    if ((int32_t)n > cap) n = (size_t)cap;
    memcpy(dst, m, n);
    return (int32_t)n;
}

// Returns 0 on ok, -1 on stat errno (sets *out_errno), -2 on not readable regular file.
int32_t td_check_readable_reg(const uint8_t *path, int32_t len, int32_t *out_errno) {
    *out_errno = 0;
    char *p = dup_cstr(path, len);
    if (!p) { *out_errno = ENOMEM; return -1; }
    struct stat st;
    if (stat(p, &st) != 0) {
        *out_errno = errno;
        free(p);
        return -1;
    }
    int ok = S_ISREG(st.st_mode) && (access(p, R_OK) == 0);
    free(p);
    return ok ? 0 : -2;
}

static int mkdir_p_mode(const char *path, mode_t mode) {
    size_t n = strlen(path);
    if (n == 0) { errno = EINVAL; return -1; }
    char *tmp = strdup(path);
    if (!tmp) { errno = ENOMEM; return -1; }
    for (size_t i = 1; i < n; i++) {
        if (tmp[i] == '/') {
            tmp[i] = '\0';
            if (mkdir(tmp, mode) != 0 && errno != EEXIST) {
                int e = errno;
                free(tmp);
                errno = e;
                return -1;
            }
            tmp[i] = '/';
        }
    }
    if (mkdir(tmp, mode) != 0 && errno != EEXIST) {
        int e = errno;
        free(tmp);
        errno = e;
        return -1;
    }
    free(tmp);
    return 0;
}

// Returns 0 ok, -1 not a private directory, -2 OS error (*out_errno set).
int32_t td_ensure_private_dir(const uint8_t *path, int32_t len, int32_t *out_errno) {
    *out_errno = 0;
    char *p = dup_cstr(path, len);
    if (!p) { *out_errno = ENOMEM; return -2; }
    if (mkdir_p_mode(p, 0700) != 0) {
        *out_errno = errno;
        free(p);
        return -2;
    }
    struct stat st;
    if (lstat(p, &st) != 0) {
        *out_errno = errno;
        free(p);
        return -2;
    }
    if (!S_ISDIR(st.st_mode) || st.st_uid != getuid()) {
        free(p);
        return -1;
    }
    if (chmod(p, 0700) != 0) {
        *out_errno = errno;
        free(p);
        return -2;
    }
    free(p);
    return 0;
}

// Returns 0 ok (*out_fd set), -1 not regular file, -2 already locked, -3 OS error (*out_errno).
int32_t td_open_lock(const uint8_t *path, int32_t len, int32_t *out_fd, int32_t *out_errno) {
    *out_fd = -1;
    *out_errno = 0;
    char *p = dup_cstr(path, len);
    if (!p) { *out_errno = ENOMEM; return -3; }
    int fd = open(p, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
    free(p);
    if (fd < 0) {
        *out_errno = errno;
        return -3;
    }
    struct stat st;
    if (fstat(fd, &st) != 0) {
        *out_errno = errno;
        close(fd);
        return -3;
    }
    if (!S_ISREG(st.st_mode)) {
        close(fd);
        return -1;
    }
    if (flock(fd, LOCK_EX | LOCK_NB) != 0) {
        int e = errno;
        close(fd);
        if (e == EWOULDBLOCK || e == EAGAIN) return -2;
        *out_errno = e;
        return -3;
    }
    g_lock_fd = fd;
    *out_fd = fd;
    return 0;
}

void td_close_fd(int32_t fd) {
    if (fd >= 0) {
        if (fd == g_lock_fd) g_lock_fd = -1;
        close(fd);
    }
}

int32_t td_is_safe_staged(const uint8_t *path, int32_t len) {
    char *p = dup_cstr(path, len);
    if (!p) return 0;
    struct stat st;
    int ok = (lstat(p, &st) == 0) && S_ISREG(st.st_mode) && !S_ISLNK(st.st_mode);
    free(p);
    return ok ? 1 : 0;
}

// Returns 0 published, 1 EEXIST collision, -1 OS error (*out_errno).
int32_t td_publish_link(const uint8_t *staged, int32_t s_len,
                        const uint8_t *dest, int32_t d_len,
                        int32_t *out_errno) {
    *out_errno = 0;
    char *sp = dup_cstr(staged, s_len);
    char *dp = dup_cstr(dest, d_len);
    if (!sp || !dp) {
        free(sp); free(dp);
        *out_errno = ENOMEM;
        return -1;
    }
    if (linkat(AT_FDCWD, sp, AT_FDCWD, dp, 0) != 0) {
        int e = errno;
        free(sp); free(dp);
        if (e == EEXIST) return 1;
        *out_errno = e;
        return -1;
    }
    if (unlink(sp) != 0) {
        int e = errno;
        free(sp); free(dp);
        *out_errno = e;
        return -1;
    }
    free(sp); free(dp);
    return 0;
}

int32_t td_getcwd(uint8_t *dst, int32_t cap) {
    if (!dst || cap <= 0) return 0;
    char buf[4096];
    if (!getcwd(buf, sizeof(buf))) return 0;
    size_t n = strlen(buf);
    if ((int32_t)n > cap) n = (size_t)cap;
    memcpy(dst, buf, n);
    return (int32_t)n;
}

typedef struct {
    uint8_t *data;
    size_t len;
    size_t cap;
} TdBuf;

static void tdbuf_append(TdBuf *b, const uint8_t *src, size_t n) {
    if (b->len + n > b->cap) {
        size_t ncap = b->cap ? b->cap * 2 : 1024;
        while (ncap < b->len + n) ncap *= 2;
        uint8_t *nd = (uint8_t *)realloc(b->data, ncap);
        if (!nd) return;
        b->data = nd;
        b->cap = ncap;
    }
    memcpy(b->data + b->len, src, n);
    b->len += n;
}

int64_t td_buf_len(uint64_t h) {
    if (!h) return 0;
    return (int64_t)((TdBuf *)(uintptr_t)h)->len;
}

int64_t td_buf_copy(uint64_t h, uint8_t *dst, int64_t cap) {
    if (!h || !dst || cap <= 0) return 0;
    TdBuf *b = (TdBuf *)(uintptr_t)h;
    size_t n = b->len;
    if ((int64_t)n > cap) n = (size_t)cap;
    if (n > 0) memcpy(dst, b->data, n);
    return (int64_t)n;
}

void td_buf_free(uint64_t h) {
    if (!h) return;
    TdBuf *b = (TdBuf *)(uintptr_t)h;
    free(b->data);
    free(b);
}

static char **unpack_argv(const char *prog, const uint8_t *packed, int32_t packed_len) {
    size_t count = 1;
    if (packed && packed_len > 0) {
        for (int32_t i = 0; i < packed_len; i++) {
            if (packed[i] == 0) count++;
        }
    }
    char **argv = (char **)calloc(count + 2, sizeof(char *));
    if (!argv) return NULL;
    size_t idx = 0;
    argv[idx++] = strdup(prog);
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

int32_t td_run_tailscale(const uint8_t *packed_args, int32_t packed_len, uint64_t *out_err_buf) {
    *out_err_buf = 0;
    char **argv = unpack_argv("tailscale", packed_args, packed_len);
    if (!argv) return 1;

    int pfd[2];
    if (pipe(pfd) != 0) {
        free_argv(argv);
        return 1;
    }

    pid_t parent_pid = getpid();
    pid_t pid = fork();
    if (pid < 0) {
        close(pfd[0]); close(pfd[1]);
        free_argv(argv);
        return 1;
    }
    if (pid == 0) {
        setsid();
#ifdef __linux__
        if (prctl(PR_SET_PDEATHSIG, SIGKILL, 0, 0, 0) != 0 || getppid() != parent_pid) {
            _exit(1);
        }
#else
        (void)parent_pid;
#endif
        signal(SIGTERM, SIG_DFL);
        signal(SIGINT, SIG_DFL);
        signal(SIGALRM, SIG_DFL);
        int devnull = open("/dev/null", O_RDWR);
        if (devnull >= 0) {
            dup2(devnull, STDIN_FILENO);
            dup2(devnull, STDOUT_FILENO);
            if (devnull > 2) close(devnull);
        }
        dup2(pfd[1], STDERR_FILENO);
        close(pfd[0]);
        close(pfd[1]);
        if (g_lock_fd >= 3) {
            close(g_lock_fd);
            g_lock_fd = -1;
        }
        execvp("tailscale", argv);
        _exit(127);
    }

    close(pfd[1]);
    g_child_pid = (sig_atomic_t)pid;
    if (g_stop) {
        signal_child(pid, SIGTERM);
        alarm(3);
    }

    TdBuf *errbuf = (TdBuf *)calloc(1, sizeof(TdBuf));
    uint8_t chunk[2048];
    for (;;) {
        ssize_t r = read(pfd[0], chunk, sizeof(chunk));
        if (r > 0) {
            if (errbuf) tdbuf_append(errbuf, chunk, (size_t)r);
        } else if (r == 0) {
            break;
        } else if (errno == EINTR) {
            continue;
        } else {
            break;
        }
    }
    close(pfd[0]);

    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
    g_child_pid = 0;
    alarm(0);
    free_argv(argv);

    *out_err_buf = (uint64_t)(uintptr_t)errbuf;
    if (WIFEXITED(status)) return (int32_t)WEXITSTATUS(status);
    if (WIFSIGNALED(status)) return -(int32_t)WTERMSIG(status);
    return 1;
}

static int find_in_path(const char *exe) {
    const char *path = getenv("PATH");
    if (!path) return 0;
    char *copy = strdup(path);
    if (!copy) return 0;
    int found = 0;
    char *save = NULL;
    for (char *dir = strtok_r(copy, ":", &save); dir; dir = strtok_r(NULL, ":", &save)) {
        char full[4096];
        int n = snprintf(full, sizeof(full), "%s/%s", dir, exe);
        if (n > 0 && n < (int)sizeof(full) && access(full, X_OK) == 0) {
            found = 1;
            break;
        }
    }
    free(copy);
    return found;
}

void td_spawn_notify(const uint8_t *packed_args, int32_t packed_len,
                     const uint8_t *open_path, int32_t open_len) {
    if (!find_in_path("notify-send")) return;
    char **argv = unpack_argv("notify-send", packed_args, packed_len);
    if (!argv) return;
    char *opath = (open_len > 0) ? dup_cstr(open_path, open_len) : NULL;

    pid_t mid = fork();
    if (mid < 0) {
        free_argv(argv);
        free(opath);
        return;
    }
    if (mid == 0) {
        setsid();
        pid_t gc = fork();
        if (gc != 0) _exit(0);
        signal(SIGTERM, SIG_DFL);
        signal(SIGINT, SIG_DFL);
        signal(SIGALRM, SIG_DFL);
        close_inherited_fds();
        int devnull = open("/dev/null", O_RDWR);
        if (devnull >= 0) {
            dup2(devnull, STDIN_FILENO);
            dup2(devnull, STDOUT_FILENO);
            dup2(devnull, STDERR_FILENO);
            if (devnull > 2) close(devnull);
        }
        if (!opath) {
            execvp("notify-send", argv);
            _exit(127);
        }
        int pfd[2];
        if (pipe(pfd) != 0) _exit(1);
        pid_t np = fork();
        if (np == 0) {
            dup2(pfd[1], STDOUT_FILENO);
            close(pfd[0]); close(pfd[1]);
            execvp("notify-send", argv);
            _exit(127);
        }
        close(pfd[1]);
        char buf[64];
        size_t total = 0;
        ssize_t r;
        while (total + 1 < sizeof(buf) && (r = read(pfd[0], buf + total, sizeof(buf) - 1 - total)) > 0) {
            total += (size_t)r;
        }
        close(pfd[0]);
        buf[total] = '\0';
        int st = 0;
        if (np > 0) waitpid(np, &st, 0);
        while (total > 0 && (buf[total - 1] == '\n' || buf[total - 1] == '\r' || buf[total - 1] == ' ' || buf[total - 1] == '\t')) {
            buf[--total] = '\0';
        }
        if (strcmp(buf, "open") == 0) {
            int dn = open("/dev/null", O_RDWR);
            if (dn >= 0) {
                dup2(dn, STDOUT_FILENO);
                if (dn > 2) close(dn);
            }
            execlp("xdg-open", "xdg-open", opath, (char *)NULL);
        }
        _exit(0);
    }
    int st = 0;
    while (waitpid(mid, &st, 0) < 0 && errno == EINTR) {}
    free_argv(argv);
    free(opath);
}
