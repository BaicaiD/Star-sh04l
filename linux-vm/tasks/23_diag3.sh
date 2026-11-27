set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"

echo "=== who includes shaaudio_sdm845.h ==="
grep -rn 'shaudio_sdm845' "$K" --include='*.c' --include='*.h' --include='Makefile' --include='Kconfig' | head -20
echo
echo "=== CONFIG_SH_AUDIO_DRIVER references (count) ==="
grep -rn 'CONFIG_SH_AUDIO_DRIVER' "$K" --include='*.c' --include='*.h' --include='Kconfig' --include='Makefile' | wc -l
echo
echo "=== Kconfig definition ==="
grep -rn -A6 'config SH_AUDIO_DRIVER' "$K" --include='Kconfig' | head -30
echo
echo "=== include/sharp contents ==="
ls -l "$K/include/sharp/"
echo
echo "=== gcc-wrapper.py ==="
cat "$K/scripts/gcc-wrapper.py"
