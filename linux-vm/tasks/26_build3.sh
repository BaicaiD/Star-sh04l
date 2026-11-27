set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"

# Sharp's OSS drop is missing include/sharp/shaudio_sdm845.h.
# Every symbol the users of that header need is already provided by
# include/sharp/shaudio_wcd934x_notifier.h and uapi/sound/asound.h,
# so a guard-only header is enough to compile.
if [ ! -f "$K/include/sharp/shaudio_sdm845.h" ]; then
  cat > "$K/include/sharp/shaudio_sdm845.h" <<'EOF'
/* include/sharp/shaudio_sdm845.h
 *
 * Reconstruction stub.  Sharp did not ship this header in the SH-04L
 * OSS release (SH-04L_030000.tar.gz), but the only users are
 * sound/core/control.c and sound/core/control_compat.c, and every
 * identifier they need is already defined by:
 *   - include/sharp/shaudio_wcd934x_notifier.h  (SM8150_NOTIFIER_*)
 *   - include/uapi/sound/asound.h               (snd_ctl_elem_hp_state,
 *                                                SNDRV_CTL_IOCTL_*)
 * Keep the guard so repeated inclusion is harmless.
 */
#ifndef SHAUDIO_SDM845_H
#define SHAUDIO_SDM845_H
#endif /* SHAUDIO_SDM845_H */
EOF
  echo "stub header written"
else
  echo "stub header already present"
fi

cd "$K" || exit 1
rm -f "$OUT/build.done"
nohup bash -c "
  cd '$K'
  make O='$OUT' ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 Image.gz
  echo \"RC=\$?\" > '$OUT/build.done'
" > "$OUT/build.log" 2>&1 &
echo "launched pid=$!"
sleep 45
echo
echo "=== errors so far ==="
grep -nE 'error:|fatal error|Error [0-9]+' "$OUT/build.log" | head -15
echo
echo "=== tail ==="
tail -5 "$OUT/build.log"
