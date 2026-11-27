set -u
echo "=== search rom ==="
find $HOME/kbuild/tools/qemu -name 'efi-virtio.rom' 2>/dev/null | head
find $HOME/kbuild/tools/qemu -name '*.rom' 2>/dev/null | head -20
echo "=== qemu share dirs ==="
ls $HOME/kbuild/tools/qemu/usr/share/qemu/ 2>/dev/null | head -20
