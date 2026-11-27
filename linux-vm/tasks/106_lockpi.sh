set -u
O=$HOME/kbuild/boot
python3 - <<'PY'
import subprocess, re
O='/home/ricewine/kbuild/boot/kernel.elf'
syms={}
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: syms[p[2]]=int(p[0],16)
        except: pass

def show(name, size):
    a=syms[name]
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+size),O],capture_output=True,text=True).stdout
    lines=[l.rstrip() for l in out.split('\n')]
    print("=== %s @0x%x (size 0x%x) ==="%(name,a,size))
    # print prologue lines
    for l in lines[:14]:
        if l.strip(): print("  "+l.strip())
    print("  ...")
    # find bl to rt_mutex_* / _raw_spin_* and show preceding 6 insns
    for i,l in enumerate(lines):
        if '\tbl\t' in l and re.search(r'(rt_mutex|proxy|_raw_spin_lock_irq\b|wake_up_q)', l):
            print("  ---- call at "+l.strip())
            for j in range(max(0,i-6), i):
                if lines[j].strip(): print("       "+lines[j].strip())
    print()

show('futex_lock_pi', 0x9e0)
PY
