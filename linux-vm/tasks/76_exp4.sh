set -u
SH=/mnt/google/Sharp/SH-04L_030000/android
echo "################ LEVEL 2 (owner = 0) ################"
bash "$SH/qemu-lab/exp4.sh" 2 2>&1 | tail -40
echo
echo "################ LEVEL 3 (owner = init_task|1) ################"
bash "$SH/qemu-lab/exp4.sh" 3 2>&1 | tail -40
