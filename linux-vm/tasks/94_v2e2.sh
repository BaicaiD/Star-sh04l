set -u
PY=/mnt/google/Sharp/SH-04L_030000/android/.tools/pylib2
O=$HOME/kbuild/boot
cp -f "$PY/vmlinux_to_elf/scripts/vmlinux_to_elf.py" "$O/v2e.py"
echo "=== usage ==="
PYTHONPATH="$PY" python3 "$O/v2e.py" --help 2>&1 | head -15
echo
echo "=== run ==="
PYTHONPATH="$PY" timeout 600 python3 "$O/v2e.py" -o "$O/kernel.elf" "$O/kernel.raw" 2>&1 | tail -20
echo "rc=$?"
ls -lh "$O/kernel.elf" 2>/dev/null || echo "no elf"
