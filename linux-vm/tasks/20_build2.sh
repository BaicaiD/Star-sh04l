set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
cd "$K" || exit 1
rm -f "$OUT/build.done"
rm -rf "$OUT/certs/signing_key.pem" "$OUT/certs/signing_key.x509" "$OUT/certs/x509.genkey"
nohup bash -c "
  cd '$K'
  make O='$OUT' ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- KCFLAGS=-fcommon -j12 Image.gz
  echo \"RC=\$?\" > '$OUT/build.done'
" > "$OUT/build.log" 2>&1 &
echo "launched pid=$!"
sleep 40
echo "=== errors so far ==="
grep -nE 'error:|Error [0-9]+|No rule to make' "$OUT/build.log" | head -20
echo
echo "=== tail ==="
tail -6 "$OUT/build.log"
