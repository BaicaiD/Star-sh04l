set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"

echo "=== vmlinux.lds.S SECTIONS tail (200-262) ==="
sed -n '200,262p' "$K/arch/arm64/kernel/vmlinux.lds.S"
echo
echo "=== BSS / SBSS macros ==="
grep -n -A10 '^#define BSS(' "$K/include/asm-generic/vmlinux.lds.h"
grep -n -A8 '^#define SBSS(' "$K/include/asm-generic/vmlinux.lds.h"

rm -f "$OUT/build.done"
nohup bash -c "
  cd '$K'
  make O='$OUT' ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 Image.gz
  echo \"RC=\$?\" > '$OUT/build.done'
" > "$OUT/build.log" 2>&1 &
echo "rebuild launched pid=$!"
