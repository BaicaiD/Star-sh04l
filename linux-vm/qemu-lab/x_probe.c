/*
 * x_probe.c - cross-task trigger probe.
 *
 * A victim thread just sleeps.  main() repeatedly calls
 * sched_setattr(victim_tid, ...) -- the PI chain therefore runs on the
 * *caller's* stack while reading the *victim's* pi_blocked_on.
 *
 * gdb plants a fake rt_mutex_waiter on the victim's stack and points
 * victim->pi_blocked_on at it.  If the fake fields survive until the chain
 * reads them, a cross-task trigger is the fix for the stack-clobbering seen
 * with the self-triggering (same-task) variant.
 */
#define _GNU_SOURCE
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/syscall.h>
#include <unistd.h>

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

static pid_t victim_tid;
static volatile int victim_ready;

static void *victim_fn(void *arg)
{
	victim_tid = (pid_t)syscall(SYS_gettid);
	victim_ready = 1;
	printf("victim: tid=%d sleeping\n", victim_tid);
	for (;;)
		pause();
	return NULL;
}

int main(void)
{
	pthread_t th;
	struct sched_attr attr;

	setvbuf(stdout, NULL, _IONBF, 0);

	memset(&attr, 0, sizeof(attr));
	attr.size = sizeof(attr);
	attr.sched_policy = SCHED_FIFO;
	attr.sched_priority = 50;

	pthread_create(&th, NULL, victim_fn, NULL);
	while (!victim_ready)
		usleep(1000);

	printf("x_probe: main tid=%d victim tid=%d\n",
	       (pid_t)syscall(SYS_gettid), victim_tid);

	for (;;) {
		syscall(SYS_sched_setattr, victim_tid, &attr, 0);
		usleep(100000);
	}
	return 0;
}
