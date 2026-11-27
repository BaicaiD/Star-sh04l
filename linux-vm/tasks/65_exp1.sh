set -u
SH=/mnt/google/Sharp/SH-04L_030000/android
echo "=== build lab initramfs ==="
bash "$SH/qemu-lab/build-lab.sh" 2>&1 | tail -20
echo
echo "=== experiment 1 ==="
bash "$SH/qemu-lab/exp1.sh" 2>&1 | tail -70
