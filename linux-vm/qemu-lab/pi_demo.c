/*
 * pi_demo.c - minimal PI-futex contention to exercise
 *             __sched_setscheduler() -> rt_mutex_adjust_pi()
 *             -> rt_mutex_adjust_prio_chain()
 *
 * Thread A takes the PI futex (becomes rt_mutex owner).
 * Thread B blocks on it (gets a real rt_mutex_waiter, B->pi_blocked_on set).
 * main() then calls sched_setattr(B) with a higher FIFO priority.
 *
 * The last step is exactly the syscall path our SH-04L exploit drives, so this
 * gives us a live, observable chain to break into with gdb.
 *
 * Build: aarch64-linux-gnu-gcc -static -O0 -g -o pi_demo pi_demo.c -lpthread
 */
#define _GNU_SOURCE
#include <errno.h>
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <linux/futex.h>

#ifndef SYS_sched_setattr
#define SYS_sched_setattr 274
#endif

struct sched_attr {
	uint32_t size;
	uint32_t sched_policy;
	uint64_t sched_flags;
	int32_t  sched_nice;
	uint32_t sched_priority;
	uint64_t sched_runtime;
	uint64_t sched_deadline;
	uint64_t sched_period;
};

static uint32_t *word;
static pid_t waiter_tid;
static volatile int waiter_ready;

static long futex6(uint32_t *uaddr, int op, uint32_t val,
		   const struct timespec *to, uint32_t *uaddr2, uint32_t val3)
{
	return syscall(SYS_futex, uaddr, op, val, to, uaddr2, val3);
}

static void *owner_thread(void *arg)
{
	long r = futex6(word, FUTEX_LOCK_PI, 0, NULL, NULL, 0);
	printf("owner: LOCK_PI -> %ld (errno=%d)\n", r, errno);
	sleep(60);
	return NULL;
}

static void *waiter_thread(void *arg)
{
	waiter_tid = (pid_t)syscall(SYS_gettid);
	waiter_ready = 1;
	long r = futex6(word, FUTEX_LOCK_PI, 0, NULL, NULL, 0);  /* blocks */
	printf("waiter: LOCK_PI returned %ld\n", r);
	return NULL;
}

int main(void)
{
	pthread_t t1, t2;
	void *p;

	setvbuf(stdout, NULL, _IONBF, 0);

	p = mmap(NULL, 4096, PROT_READ | PROT_WRITE,
		 MAP_SHARED | MAP_ANONYMOUS, -1, 0);
	if (p == MAP_FAILED) { perror("mmap"); return 1; }
	word = p;
	*word = 0;

	printf("pi_demo: pid=%d futex_word=%p\n", getpid(), word);

	pthread_create(&t1, NULL, owner_thread, NULL);
	usleep(200000);
	pthread_create(&t2, NULL, waiter_thread, NULL);

	while (!waiter_ready)
		usleep(10000);
	usleep(500000);

	printf("pi_demo: waiter tid=%d now blocked on the PI futex\n", waiter_tid);
	printf("pi_demo: calling sched_setattr(SCHED_FIFO,50) on it\n");

	struct sched_attr attr;
	memset(&attr, 0, sizeof(attr));
	attr.size = sizeof(attr);
	attr.sched_policy = SCHED_FIFO;
	attr.sched_priority = 50;

	long r = syscall(SYS_sched_setattr, waiter_tid, &attr, 0);
	printf("pi_demo: sched_setattr -> %ld errno=%d\n", r, errno);

	printf("pi_demo: done, parking\n");
	for (;;)
		pause();
	return 0;
}
