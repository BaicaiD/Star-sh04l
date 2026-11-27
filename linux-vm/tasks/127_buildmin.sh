set -u
KL=$HOME/kbuild/lab
cat > "$KL/root/qemu_min.c" <<'EOF'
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

static uint32_t f_pi   = 0;
static volatile int go = 0;

static void *thread_b(void *arg) {
  (void)arg;
  syscall(SYS_futex, &f_pi, FUTEX_LOCK_PI, 0, NULL, NULL, 0);
  __atomic_store_n(&go, 1, __ATOMIC_RELEASE);
  for (;;) pause();
  return NULL;
}

int main(void) {
  pthread_t tb;
  pthread_create(&tb, NULL, thread_b, NULL);
  while (!__atomic_load_n(&go, __ATOMIC_ACQUIRE)) usleep(1000);
  printf("qemu_min: up\n");
  fflush(stdout);
  for (;;) sleep(1);
  return 0;
}
EOF
cd "$KL/root"
aarch64-linux-gnu-gcc -static -O1 -pthread -o qemu_min qemu_min.c 2>&1 | head -20
ls -la qemu_min && echo "BUILD OK"
