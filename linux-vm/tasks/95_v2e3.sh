set -u
PY=/mnt/google/Sharp/SH-04L_030000/android/.tools/pylib2
O=$HOME/kbuild/boot
echo "=== run ==="
PYTHONPATH="$PY" timeout 900 python3 "$O/v2e.py" "$O/kernel.raw" "$O/kernel.elf" 2>&1 | tail -25
echo
ls -lh "$O/kernel.elf" 2>/dev/null || echo "no elf"
