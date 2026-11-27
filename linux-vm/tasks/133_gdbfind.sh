set -u
echo "=== gdb variants ==="
ls /usr/bin/*gdb* 2>/dev/null
echo "---"
for g in gdb-multiarch aarch64-linux-gnu-gdb; do
  command -v $g >/dev/null 2>&1 && echo "FOUND: $g" || echo "MISSING: $g"
done
echo "=== toolchain dir ==="
ls $HOME/toolchains 2>/dev/null | head
find $HOME/toolchains -maxdepth 3 -name '*gdb*' 2>/dev/null | head
