set -u
O=$HOME/kbuild/boot
echo "=== futex symbols ==="
grep -E ' (do_futex|SyS_futex|futex_lock_pi|futex_wait_requeue_pi|futex_wait|futex_requeue|futex_proxy_trylock_atomic|rt_mutex_start_proxy_lock|rt_mutex_lock)$' "$O/device_syms.txt"
echo
python3 - <<'PY'
import subprocess, re
O='/home/ricewine/kbuild/boot/kernel.elf'
syms={}
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: syms[p[2]]=int(p[0],16)
        except: pass
def dis(name, n=0x140):
    a=syms.get(name)
    if a is None:
        print("  %s NOT FOUND"%name); return None
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+n),O],capture_output=True,text=True).stdout
    print("=== %s @0x%x ==="%(name,a))
    for l in out.split('\n'):
        if re.search(r'(sub\tsp|add\tx29|add\tx\d+, x29, #-|add\tx\d+, sp, #|bl\t.*(rt_mutex|futex))', l):
            print("  "+l.strip())
    print()
    return a
for n in ('futex_lock_pi','futex_wait_requeue_pi','do_futex'):
    dis(n)
PY
