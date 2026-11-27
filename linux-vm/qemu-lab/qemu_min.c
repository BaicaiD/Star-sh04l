/*
 * qemu_min.c —— 最小复现：只验证"链拿到假锁后为什么二次 trylock 必失败"
 *
 * 思路：不依赖 futex / 不依赖 UAF。
 * 直接把 task->pi_blocked_on 通过一个桩函数写进去（用 QEMU gdb 完成），
 * 然后调用 sched_setscheduler 触发 rt_mutex_adjust_pi。
 *
 * 但更简单的做法：用一个真实的 PI futex 造出 waiter，再在 gdb 里改它的 lock 字段。
 * 这里只负责"制造一个真实的 pi_blocked_on"，后续全部交给 gdb。
 */
#define _GNU_SOURCE
#include <errno.h>
#include <linux/futex.h>
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

static uint32_t f_pi      = 0;   /* PI futex, 被线程 B 持有 */
static uint32_t f_chain   = 0;   /* PI futex, 线程 B 在此阻塞 */
static volatile int go    = 0;

static void *thread_b(void *arg) {
  (void)arg;
  /* 1) 锁住 f_pi，成为 owner */
  syscall(SYS_futex, &f_pi, FUTEX_LOCK_PI, 0, NULL, NULL, 0);
  /* 2) 在 f_chain 上做 PI 等待 -> 内核分配 rt_mutex_waiter，
   *    并把它挂到当前 task 的 pi_blocked_on 上
   *    但阻塞在用户态我们看不到，改成：短暂持有后释放，留下时序 */
  __atomic_store_n(&go, 1, __ATOMIC_RELEASE);
  /* 让 f_chain 保持未锁，这样 B 只是持有 f_pi */
  for (;;) {
    pause();
  }
  return NULL;
}

int main(void) {
  pthread_t tb;
  pthread_create(&tb, NULL, thread_b, NULL);
  while (!__atomic_load_n(&go, __ATOMIC_ACQUIRE)) {
    usleep(1000);
  }
  printf("qemu_min: tid_b=%d\n", (int)tb);
  fflush(stdout);
  /* 保持存活，等 gdb 操作 */
  for (;;) {
    sleep(1);
  }
  return 0;
}
