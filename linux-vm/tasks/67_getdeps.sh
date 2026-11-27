set -u
T=$HOME/kbuild/tools/qemu
cd "$HOME/kbuild/dl" || exit 1
apt-get download libpmem1 librdmacm1 libibverbs1 libslirp0 liburing2 libaio1 2>&1 | tail -3
for d in libpmem1_*.deb librdmacm1_*.deb libibverbs1_*.deb libslirp0_*.deb liburing2_*.deb libaio1_*.deb; do
  if [ -f "$d" ]; then dpkg-deb -x "$d" "$T"; fi
done
echo
echo "=== extracted libs ==="
ls "$T/usr/lib/x86_64-linux-gnu/" 2>/dev/null
echo
echo "=== remaining missing ==="
LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" ldd "$T/usr/bin/qemu-system-aarch64" 2>&1 | grep -i 'not found' || echo "NONE"
echo
echo "=== version ==="
LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" "$T/usr/bin/qemu-system-aarch64" --version 2>&1 | head -2
