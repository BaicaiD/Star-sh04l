set -u
# stop the stock 4.14.190 download, we have the real device source now
pkill -f 'linux-4.14.190.tar.xz' 2>/dev/null || true
rm -f "$HOME/kbuild/dl/linux-4.14.190.tar.xz"

mkdir -p "$HOME/kbuild/src"
cd "$HOME/kbuild/src" || exit 1

if [ ! -d SH-04L_030000/LINUX/android/kernel/msm-4.14 ]; then
  echo "=== extracting kernel subtree ==="
  time tar xzf "$HOME/File/SH-04L_030000.tar.gz" SH-04L_030000/LINUX/android/kernel
  echo "extract rc=$?"
else
  echo "already extracted"
fi

K=$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14
echo
echo "=== sizes ==="
du -sh "$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel"
du -sh "$K"
df -h /home | tail -1
echo
echo "=== kernel version ==="
head -5 "$K/Makefile"
echo
echo "=== arm64 defconfigs ==="
ls -1 "$K/arch/arm64/configs/" 2>/dev/null | head -60
echo
echo "=== build entry points ==="
ls -1 "$K" | head -40
