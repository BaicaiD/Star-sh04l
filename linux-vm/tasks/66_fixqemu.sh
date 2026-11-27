set -u
T=$HOME/kbuild/tools/qemu
echo "=== lib dir ==="
ls -l "$T/usr/lib/x86_64-linux-gnu/" 2>/dev/null | head -20
echo
echo "=== find libpmem ==="
find "$T" -name 'libpmem*' 2>/dev/null
find "$HOME/kbuild/dl" -name 'libpmem*' 2>/dev/null
echo
echo "=== ldd ==="
LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" ldd "$T/usr/bin/qemu-system-aarch64" 2>&1 | grep -i 'not found' || echo "no missing libs"
echo
echo "=== version test ==="
LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" "$T/usr/bin/qemu-system-aarch64" --version 2>&1 | head -3
