set -u
SH=/mnt/google/Sharp/SH-04L_030000/android
bash "$SH/qemu-lab/build-lab.sh" 2>&1 | tail -6
echo
bash "$SH/qemu-lab/exp3.sh" 2>&1 | tail -45
