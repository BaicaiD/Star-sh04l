set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== copy_msghdr_from_user ==="
sed -n '/^static int copy_msghdr_from_user/,/^}/p' "$K/net/socket.c"
echo
echo "=== move_addr_to_kernel ==="
sed -n '191,225p' "$K/net/socket.c"
echo
echo "=== unix_stream_sendmsg msg_namelen check ==="
grep -n -A12 'msg->msg_namelen' "$K/net/unix/af_unix.c" | sed -n '1,40p'
