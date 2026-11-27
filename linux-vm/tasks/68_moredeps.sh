set -u
T=$HOME/kbuild/tools/qemu
cd "$HOME/kbuild/dl" || exit 1
for round in 1 2 3; do
  MISSING=$(LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" ldd "$T/usr/bin/qemu-system-aarch64" 2>/dev/null | awk '/not found/ {print $1}')
  [ -z "$MISSING" ] && break
  echo "round $round missing: $MISSING"
  PKGS=""
  for so in $MISSING; do
    case "$so" in
      libndctl.so.6)  PKGS="$PKGS libndctl6" ;;
      libdaxctl.so.1) PKGS="$PKGS libdaxctl1" ;;
      libkmod.so.2)   PKGS="$PKGS libkmod2" ;;
      libjson-c.so.5) PKGS="$PKGS libjson-c5" ;;
      libcapstone.so.4) PKGS="$PKGS libcapstone4" ;;
      libzstd.so.1)   PKGS="$PKGS libzstd1" ;;
      libnettle.so.8) PKGS="$PKGS libnettle8" ;;
      libgnutls.so.30) PKGS="$PKGS libgnutls30" ;;
      *) echo "  (no mapping for $so)" ;;
    esac
  done
  [ -z "$PKGS" ] && break
  apt-get download $PKGS >/dev/null 2>&1 || apt-get download $PKGS 2>&1 | tail -2
  for d in $PKGS; do
    for f in ${d}_*.deb; do [ -f "$f" ] && dpkg-deb -x "$f" "$T"; done
  done
done
echo
echo "=== final check ==="
LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" ldd "$T/usr/bin/qemu-system-aarch64" 2>&1 | grep -i 'not found' || echo "ALL OK"
LD_LIBRARY_PATH="$T/usr/lib/x86_64-linux-gnu" "$T/usr/bin/qemu-system-aarch64" --version 2>&1 | head -2
