set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== move_addr_to_kernel call sites in net/socket.c ==="
grep -n 'move_addr_to_kernel' "$K/net/socket.c"
echo
echo "=== ___sys_sendmsg source ==="
sed -n '/^static int ___sys_sendmsg/,/^}/p' "$K/net/socket.c" | head -80
