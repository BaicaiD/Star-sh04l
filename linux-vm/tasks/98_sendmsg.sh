set -u
O=$HOME/kbuild/boot
echo "=== symbols of interest ==="
grep -E ' (___sys_sendmsg|SyS_sendmsg|__sys_sendmsg|___sys_recvmsg|do_futex|SyS_futex)$' "$O/device_syms.txt"
echo
A=$(grep -E ' ___sys_sendmsg$' "$O/device_syms.txt" | awk '{print $1}')
echo "___sys_sendmsg at 0x$A"
python3 - "$A" <<'PY'
import sys, subprocess
a = int(sys.argv[1], 16)
start, stop = a, a + 0x900
out = subprocess.run(['aarch64-linux-gnu-objdump','-d',
                      '--start-address=0x%x'%start,'--stop-address=0x%x'%stop,
                      '/home/ricewine/kbuild/boot/kernel.elf'],
                     capture_output=True, text=True).stdout
lines = out.split('\n')
for i,l in enumerate(lines):
    if any(k in l for k in ('copy_from_user','_copy_from_user','add\tx','sub\tsp','stp\tx29','sub\tx29','add\tx29')):
        print(l)
PY
