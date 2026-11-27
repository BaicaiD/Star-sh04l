set -u
O=$HOME/kbuild/boot
echo "=== poll symbols ==="
grep -E ' (SyS_ppoll|SyS_poll|do_sys_poll|__arm64_sys_ppoll)$' "$O/device_syms.txt"
echo
for s in SyS_ppoll SyS_poll do_sys_poll; do
  A=$(grep -E " $s\$" "$O/device_syms.txt" | awk '{print $1}')
  [ -z "$A" ] && continue
  echo "=== $s at 0x$A ==="
  aarch64-linux-gnu-objdump -d --start-address=0x$A --stop-address=$((0x$A + 0x120)) "$O/kernel.elf" 2>/dev/null | sed -n '6,40p'
  echo
done
