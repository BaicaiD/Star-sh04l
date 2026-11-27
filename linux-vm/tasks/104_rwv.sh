set -u
O=$HOME/kbuild/boot
echo "=== writev/readv symbols ==="
grep -E ' (SyS_writev|SyS_readv|vfs_writev|vfs_readv|do_iter_readv_writev|__vfs_writev)$' "$O/device_syms.txt"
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
def dis(name, n=0x100):
    a=syms.get(name)
    if a is None: 
        print("  %s not found"%name); return
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+n),O],capture_output=True,text=True).stdout
    print("=== %s @0x%x ==="%(name,a))
    for l in out.split('\n'):
        if re.search(r'(sub\tsp|add\tx29|stp\tx29|add\tx\d+, sp, #|mov\tx\d+, sp)', l):
            print("  "+l.strip())
    print()
for n in ('SyS_writev','vfs_writev','do_iter_readv_writev','SyS_readv','vfs_readv'):
    dis(n)
PY
