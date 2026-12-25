/* The system calls newlib needs, for a leeos user program: each one is an
   `ecall` to the kernel (a7 = number, a0-a2 = arguments, result in a0;
   see src/Leeos/Abi.lee). */
#include <errno.h>
#include <stdint.h>
#include <sys/stat.h>

static long sys3(long n, long a, long b, long c) {
    register long a7 __asm__("a7") = n;
    register long a0 __asm__("a0") = a;
    register long a1 __asm__("a1") = b;
    register long a2 __asm__("a2") = c;
    __asm__ volatile("ecall" : "+r"(a0) : "r"(a7), "r"(a1), "r"(a2) : "memory");
    return a0;
}

int _write(int fd, const char *buf, int n) { return (int)sys3(5, fd, (long)buf, n); }
int _read(int fd, char *buf, int n) { return (int)sys3(7, fd, (long)buf, n); }

void *_sbrk(intptr_t inc) {
    long r = sys3(6, inc, 0, 0);
    if (r == -1) {
        errno = ENOMEM;
        return (void *)-1;
    }
    return (void *)r;
}

void _exit(int code) {
    sys3(2, code, 0, 0);
    for (;;) {
    }
}

int _getpid(void) { return (int)sys3(3, 0, 0, 0); }

#include <string.h>
int _open(const char *p, int f, int m) {
    (void)f; (void)m;
    long r = sys3(10, (long)p, (long)strlen(p), 0);
    if (r == -1) {
        errno = ENOENT;
        return -1;
    }
    return (int)r;
}
int _close(int fd) { return fd < 3 ? 0 : (int)sys3(11, fd, 0, 0); }
int _lseek(int fd, int off, int whence) { (void)fd; (void)off; (void)whence; return 0; }
int _fstat(int fd, struct stat *st) {
    memset(st, 0, sizeof *st);
    if (fd < 3) {
        st->st_mode = S_IFCHR;
        return 0;
    }
    long n = sys3(12, fd, 0, 0);
    if (n == -1) {
        errno = EBADF;
        return -1;
    }
    st->st_mode = S_IFREG;
    st->st_size = n;
    return 0;
}
int _stat(const char *p, struct stat *st) {
    int fd = _open(p, 0, 0);
    if (fd < 0) return -1;
    int r = _fstat(fd, st);
    _close(fd);
    return r;
}
int stat(const char *p, struct stat *st) { return _stat(p, st); }
int _isatty(int fd) { return fd < 3; }
int _kill(int pid, int sig) { (void)pid; (void)sig; errno = EINVAL; return -1; }
int _gettimeofday(void *tv, void *tz) { (void)tv; (void)tz; return -1; }

/* ---- leeos system calls for Lee programs (`Leeos.User`) ---- */
uint64_t leeos_u_syscall(uint64_t n, uint64_t a, uint64_t b, uint64_t c) {
    return (uint64_t)sys3((long)n, (long)a, (long)b, (long)c);
}

uint64_t leeos_u_spawn(const char *name) { return (uint64_t)sys3(8, (long)name, (long)strlen(name), 0); }

static uint64_t wait_code;
uint64_t leeos_u_wait(void) { return (uint64_t)sys3(9, (long)&wait_code, 0, 0); }
uint64_t leeos_u_wait_code(void) { return wait_code; }

/* The i-th directory entry: its size (2^64 - 1 past the end); its name is
   kept for leeos_u_dirent_name. */
static char dirent_name[64];
uint64_t leeos_u_dirent(uint64_t i) { return (uint64_t)sys3(13, (long)i, (long)dirent_name, sizeof dirent_name); }
uint64_t leeos_u_dirent_char(uint64_t k) { return k < sizeof dirent_name ? (uint8_t)dirent_name[k] : 0; }

/* Whole files for Lee programs (Lee's bare-metal runtime has no file
   system: doc/lee-requests.md #13). Size, or 2^64 - 1 if there is no such
   file; the contents as a C string (NUL bytes end it early). */
#include <stdlib.h>
uint64_t leeos_u_file_size(const char *path) {
    long fd = sys3(10, (long)path, (long)strlen(path), 0);
    if (fd == -1) return ~0ULL;
    long n = sys3(12, fd, 0, 0);
    sys3(11, fd, 0, 0);
    return (uint64_t)n;
}
const char *leeos_u_read_file(const char *path) {
    static char *buf;
    free(buf);
    buf = 0;
    long fd = sys3(10, (long)path, (long)strlen(path), 0);
    if (fd == -1) return "";
    long n = sys3(12, fd, 0, 0);
    buf = malloc(n + 1);
    long got = 0;
    while (got < n) {
        long r = sys3(7, fd, (long)(buf + got), n - got);
        if (r <= 0 || r == -1) break;
        got += r;
    }
    buf[got] = 0;
    sys3(11, fd, 0, 0);
    return buf;
}

/* Yields n times (a C loop: Lee loops use stack on bare metal,
   doc/lee-requests.md #16); for tests. */
uint64_t leeos_u_yield_n(uint64_t n) {
    for (uint64_t i = 0; i < n; i++) sys3(4, 0, 0, 0);
    return n;
}
