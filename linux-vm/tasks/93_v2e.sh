set -u
PY=/mnt/google/Sharp/SH-04L_030000/android/.tools/pylib2
S=$PY/vmlinux_to_elf/scripts/vmlinux_to_elf.py
O=$HOME/kbuild/boot
echo "=== tool present? ==="
ls -l "$S" 2>/dev/null || { echo "missing $S"; ls "$PY"; exit 1; }
echo
python3 -c "import sys; sys.path.insert(0,'$PY'); import vmlinux_to_elf; print('module ok')" 2>&1 | tail -3
echo
echo "=== run vmlinux-to-elf ==="
PYTHONPATH="$PY" timeout 300 python3 "$S" "$O/kernel.raw" "$O/kernel.elf" 2>&1 | tail -25
echo "rc=$?"
ls -lh "$O/kernel.elf" 2>/dev/null || echo "no elf produced"
