/* The system calls Lee's C library needs (_write, _read, _sbrk, _exit), for a leeos user program: each one is an
   `ecall` to the kernel (a7 = number, a0-a2 = arguments, result in a0;
   see src/Leeos/Abi.lee). */
#include <errno.h>
#include <stdint.h>

static long sys3(long n, long a, long b, long c) {
    register long a7 __asm__("a7") = n;
    register long a0 __asm__("a0") = a;
    register long a1 __asm__("a1") = b;
    register long a2 __asm__("a2") = c;
    __asm__ volatile("ecall" : "+r"(a0) : "r"(a7), "r"(a1), "r"(a2) : "memory");
    return a0;
}

/* fds 0-2 are the console; others are files opened with _open, read-only
   until the kernel writes files (roadmap v0.10). */
int _write(int fd, const char *buf, int n) {
    if (fd > 2) {
        errno = EBADF;
        return -1;
    }
    return (int)sys3(5, fd, (long)buf, n);
}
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

/* Files, for Lee's C library (fopen, fclose, fseek), so that IO.FS.readFile
   and the like reach the kernel (tools/ucc.sh builds with
   -DLEE_STDIO_FILES). Flags as newlib: O_ACCMODE 3, O_RDONLY 0. */
int _open(const char *path, int flags, int mode) {
    (void)mode;
    if ((flags & 3) != 0) {
        errno = EACCES;
        return -1;
    }
    long r = sys3(10, (long)path, (long)strlen(path), 0);
    if (r == -1) {
        errno = ENOENT;
        return -1;
    }
    return (int)r;
}
int _close(int fd) { return fd < 3 ? 0 : (int)sys3(11, fd, 0, 0); }
long _lseek(int fd, long off, int whence) {
    (void)fd; (void)off; (void)whence;
    errno = EINVAL;
    return -1;
}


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

/* Yields n times (a C loop: Lee loops use stack on bare metal,
   doc/lee-requests.md #16); for tests. */
uint64_t leeos_u_yield_n(uint64_t n) {
    for (uint64_t i = 0; i < n; i++) sys3(4, 0, 0, 0);
    return n;
}
