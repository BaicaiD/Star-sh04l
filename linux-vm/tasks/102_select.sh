set -u
O=$HOME/kbuild/boot
echo "=== select-related symbols ==="
grep -E ' (core_sys_select|do_pselect|SyS_pselect6|SyS_select|__x64_sys_select|do_select)$' "$O/device_syms.txt"
echo
A=$(grep -E ' core_sys_select$' "$O/device_syms.txt" | awk '{print $1}')
echo "core_sys_select at 0x$A"
python3 - "$A" <<'PY'
import sys, subprocess
a=int(sys.argv[1],16)
out=subprocess.run(['aarch64-linux-gnu-objdump','-d',
   '--start-address=0x%x'%a,'--stop-address=0x%x'%(a+0x140),
   '/home/ricewine/kbuild/boot/kernel.elf'],capture_output=True,text=True).stdout
for l in out.split('\n'):
    if any(k in l for k in ('sub\tsp','add\tx29','stp\tx29','add\tx','sub\tx29','bl\t')):
        print(l)
PY
echo
echo "=== SyS_pselect6 / do_pselect prologues ==="
for s in SyS_pselect6 do_pselect; do
  A=$(grep -E " $s\$" "$O/device_syms.txt" | awk '{print $1}')
  [ -z "$A" ] && { echo "$s not found"; continue; }
  echo "--- $s at 0x$A"
  aarch64-linux-gnu-objdump -d --start-address=0x$A --stop-address=$((0x$A + 0x80)) "$O/kernel.elf" 2>/dev/null | sed -n '6,16p'
done
