set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
D="$HOME/kbuild/upstream"
mkdir -p "$D"
BASE=https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain
for f in kernel/locking/rtmutex.c kernel/locking/rtmutex_common.h kernel/futex.c kernel/sched/core.c include/linux/rtmutex.h; do
  out="$D/$(echo $f | tr / _)"
  if [ ! -s "$out" ]; then
    curl -fsSL --max-time 60 "$BASE/$f?h=v4.14.190" -o "$out" || echo "FETCH FAIL $f"
  fi
done
ls -l "$D"
echo
for pair in "kernel/locking/rtmutex.c:kernel_locking_rtmutex.c" "kernel/locking/rtmutex_common.h:kernel_locking_rtmutex_common.h" "kernel/futex.c:kernel_futex.c" "include/linux/rtmutex.h:include_linux_rtmutex.h"; do
  src="${pair%%:*}"; up="${pair##*:}"
  echo "=== $src vs upstream 4.14.190 ==="
  if [ -s "$D/$up" ]; then
    diff -u "$K/$src" "$D/$up" > /tmp/d.txt 2>&1 || true
    echo "diff lines: $(wc -l < /tmp/d.txt)"
    echo "hunks: $(grep -c '^@@' /tmp/d.txt || echo 0)"
  else
    echo "missing upstream file"
  fi
  echo
done
