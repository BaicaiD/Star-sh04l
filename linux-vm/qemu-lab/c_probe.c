/*
 * c_probe.c - cross-task trigger probe, victim = PID 1.
 *
 * main() loops calling sched_setattr(1, SCHED_FIFO) so the PI chain runs on
 * main's stack while reading PID 1's pi_blocked_on.  gdb plants a fake
 * waiter on PID 1's stack; if it survives until the chain reads it, the
 * cross-task trigger is the fix for the self-trigger stack clobbering.
 */
#define _GNU_SOURCE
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

int main(void)
{
	struct sched_attr attr;

	setvbuf(stdout, NULL, _IONBF, 0);

	memset(&attr, 0, sizeof(attr));
	attr.size = sizeof(attr);
	attr.sched_policy = SCHED_FIFO;
	attr.sched_priority = 50;

	printf("c_probe: tid=%d, hammering sched_setattr(1)\n",
	       (pid_t)syscall(SYS_gettid));

	for (;;) {
		syscall(SYS_sched_setattr, 1, &attr, 0);
		usleep(100000);
	}
	return 0;
}
