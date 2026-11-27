set -u
SH=/mnt/google/Sharp/SH-04L_030000/android
bash "$SH/qemu-lab/build-lab.sh" >/dev/null 2>&1
echo "########## CONTROL ##########"
bash "$SH/qemu-lab/exp2.sh" control 2>&1 | tail -20
echo
echo "########## LOCKED ##########"
bash "$SH/qemu-lab/exp2.sh" locked 2>&1 | tail -40
