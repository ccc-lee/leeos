/* leeos's C runtime for the kernel on QEMU `virt` (supervisor mode, paging
   off): the system calls Lee's C library needs (output to the 16550 UART, a heap
   between the kernel image and the page frames, exit through the test
   device: pass 0x5555, fail 0x3333 | code << 16), and the few machine
   operations the Lee kernel calls through `@[extern_c]` (CSRs, fences).
   Policy lives in Lee; this file is mechanism. */
#include <errno.h>
#include <stdint.h>
#include <stdio.h>

#define UART ((volatile uint8_t *)0x10000000)
#define UART_LSR ((volatile uint8_t *)0x10000005)
#define TEST ((volatile uint32_t *)0x100000)

extern char __heap_start[], __heap_end[], __frames_start[], __frames_end[], __kernel_end[];
static char *brk = __heap_start;

static void putc_uart(char c) {
    while (!(*UART_LSR & 0x20)) {
    }
    *UART = (uint8_t)c;
}

/* Used by the machine-mode trap handler in firmware.S. */
void leeos_m_puts(const char *s) {
    while (*s) putc_uart(*s++);
}
void leeos_m_hex(uint64_t x) {
    putc_uart(' ');
    for (int i = 60; i >= 0; i -= 4) putc_uart("0123456789abcdef"[(x >> i) & 15]);
}

int _write(int fd, const char *buf, int n) {
    (void)fd;
    for (int i = 0; i < n; i++) {
        if (buf[i] == '\n') putc_uart('\r');
        putc_uart(buf[i]);
    }
    return n;
}

void *_sbrk(intptr_t inc) {
    if (brk + inc > __heap_end) {
        errno = ENOMEM;
        return (void *)-1;
    }
    char *old = brk;
    brk += inc;
    return old;
}

void _exit(int code) {
    *TEST = code == 0 ? 0x5555 : (0x3333 | ((uint32_t)code << 16));
    for (;;) {
    }
}

/* Lee's libc reads standard input through _read: the kernel reads the
   console itself (Raw), so stdin is at its end. */
int _read(int fd, char *buf, int n) { (void)fd; (void)buf; (void)n; return 0; }


/* ---- machine operations for the Lee kernel (`Leeos.Machine`) ---- */

uint64_t leeos_frames_start(void) { return (uint64_t)__frames_start; }
uint64_t leeos_frames_end(void) { return (uint64_t)__frames_end; }
uint64_t leeos_kernel_end(void) { return (uint64_t)__kernel_end; }

uint64_t leeos_time(void) {
    uint64_t t;
    __asm__ volatile("rdtime %0" : "=r"(t));
    return t;
}

uint64_t leeos_sstatus(void) {
    uint64_t x;
    __asm__ volatile("csrr %0, sstatus" : "=r"(x));
    return x;
}

/* Flushes the kernel's standard output (Machine.flush). */
uint64_t leeos_flush(void) {
    fflush(stdout);
    return 0;
}

/* A memory fence (device rings). */
uint64_t leeos_fence(void) {
    __asm__ volatile("fence rw, rw" ::: "memory");
    return 0;
}

/* Stops the machine through the test device. */
uint64_t leeos_halt(uint64_t code) {
    _exit((int)code);
    return 0;
}

/* ---- user mode ---- */

/* Arms the supervisor timer (Sstc) `delta` ticks from now and enables its
   interrupt; it is taken only in user mode. 0 disarms it. */
uint64_t leeos_set_timer(uint64_t delta) {
    uint64_t t;
    __asm__ volatile("rdtime %0" : "=r"(t));
    __asm__ volatile("csrw 0x14d, %0" ::"r"(delta ? t + delta : ~0ULL)); /* stimecmp */
    __asm__ volatile("csrs sie, %0" ::"r"(1 << 5));
    return 0;
}

/* Byte operations on physical memory (kernel addresses), for speed. */
uint64_t leeos_zero(uint64_t addr, uint64_t n) {
    uint8_t *p = (uint8_t *)addr;
    for (uint64_t i = 0; i < n; i++) p[i] = 0;
    return 0;
}

uint64_t leeos_copy(uint64_t dst, uint64_t src, uint64_t n) {
    uint8_t *d = (uint8_t *)dst, *s = (uint8_t *)src;
    for (uint64_t i = 0; i < n; i++) d[i] = s[i];
    return 0;
}

/* fence.i after writing code into a process's pages. */
uint64_t leeos_fence_i(void) {
    __asm__ volatile(".word 0x0000100f" ::: "memory"); /* fence.i */
    return 0;
}

/* The programs linked into the kernel image (tools/embed.sh); none by default. */
__attribute__((weak)) uint64_t leeos_progs(void) { return 0; }

/* 16- and 32-bit volatile accesses (Std.Raw has 8 and 64): virtio-mmio
   registers must be read and written 32 bits at a time, its rings have
   16-bit fields. */
uint64_t leeos_load32(uint64_t a) { return *(volatile uint32_t *)a; }
uint64_t leeos_store32(uint64_t a, uint64_t v) { *(volatile uint32_t *)a = (uint32_t)v; return 0; }
uint64_t leeos_load16(uint64_t a) { return *(volatile uint16_t *)a; }
uint64_t leeos_store16(uint64_t a, uint64_t v) { *(volatile uint16_t *)a = (uint16_t)v; return 0; }
