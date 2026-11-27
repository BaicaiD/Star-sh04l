set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
cd "$K" || exit 1
rm -f "$OUT/build.log" "$OUT/build.done"
nohup bash -c "
  cd '$K'
  make O='$OUT' ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- KCFLAGS=-fcommon -j12 Image.gz
  echo \"RC=\$?\" > '$OUT/build.done'
" > "$OUT/build.log" 2>&1 &
echo "launched pid=$!"
sleep 25
echo
echo "=== first 40 log lines ==="
head -40 "$OUT/build.log"
echo
echo "=== running? ==="
pgrep -af 'make.*Image.gz' | head -3
