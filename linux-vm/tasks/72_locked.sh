set -u
SH=/mnt/google/Sharp/SH-04L_030000/android
echo "########## LOCKED wait_lock ##########"
bash "$SH/qemu-lab/exp2.sh" locked 2>&1 | tail -45
