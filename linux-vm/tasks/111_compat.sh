set -u
python3 - <<'PY'
import subprocess, re
O='/home/ricewine/kbuild/boot/kernel.elf'
syms={}
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: syms[p[2]]=int(p[0],16)
        except: pass

def dump(name, size=0x120):
    a=syms.get(name)
    if a is None:
        print("=== %s NOT FOUND"%name); return
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+size),O],capture_output=True,text=True).stdout
    print("=== %s @0x%x ==="%(name,a))
    for l in out.split('\n'):
        if re.search(r'(sub\tsp, sp, #|stp\tx29, x30, \[sp, #-|add\tx\d+, sp, #|bl\t)', l):
            print("   "+l.strip())
    print()

for n in ('compat_SyS_futex','compat_sys_futex','compat_SyS_readv','compat_sys_readv','do_readv','vfs_readv'):
    dump(n)
print("=== entry stubs ===")
for n in ('el0_svc_compat','el0_svc','el0_sync_compat','el0_svc_naked'):
    a=syms.get(n)
    print("  %-20s %s"%(n, ("0x%x"%a) if a else "not found"))
PY
