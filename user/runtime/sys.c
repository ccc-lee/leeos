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
int _close(int fd) { (void)fd; return -1; }
int _lseek(int fd, int off, int whence) { (void)fd; (void)off; (void)whence; return 0; }
int _fstat(int fd, struct stat *st) { (void)fd; st->st_mode = S_IFCHR; return 0; }
int _isatty(int fd) { (void)fd; return 1; }
int _kill(int pid, int sig) { (void)pid; (void)sig; errno = EINVAL; return -1; }
int _open(const char *p, int f, int m) { (void)p; (void)f; (void)m; return -1; }
int _gettimeofday(void *tv, void *tz) { (void)tv; (void)tz; return -1; }

/* ---- leeos system calls for Lee programs (`Leeos.User`) ---- */
uint64_t leeos_u_syscall(uint64_t n, uint64_t a, uint64_t b, uint64_t c) {
    return (uint64_t)sys3((long)n, (long)a, (long)b, (long)c);
}

#include <string.h>
uint64_t leeos_u_spawn(const char *name) { return (uint64_t)sys3(8, (long)name, (long)strlen(name), 0); }

static uint64_t wait_code;
uint64_t leeos_u_wait(void) { return (uint64_t)sys3(9, (long)&wait_code, 0, 0); }
uint64_t leeos_u_wait_code(void) { return wait_code; }
