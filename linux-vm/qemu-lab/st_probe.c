/*
 * st_probe.c - repeatedly call sched_setattr(self) so gdb has a stable
 * syscall boundary to instrument.
 *
 * Used to measure how deep __sched_setscheduler()/rt_mutex_adjust_prio_chain()
 * reach into the kernel stack, which decides where a fake rt_mutex can live
 * without being overwritten by the very syscall that triggers the chain.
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

	printf("st_probe: pid=%d spinning on sched_setattr(self)\n", getpid());

	for (;;) {
		syscall(SYS_sched_setattr, 0, &attr, 0);
		usleep(100000);
	}
	return 0;
}
