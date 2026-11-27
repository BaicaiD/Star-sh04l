set -u
L=$HOME/kbuild/qemu-lab
ls -la "$L" 2>/dev/null | head -30
echo "=== running qemu? ==="
ps aux | grep -c '[q]emu-system'
echo "=== images ==="
ls -la "$L"/*.cpio* "$L"/*Image* "$L"/bzImage* 2>/dev/null | head
