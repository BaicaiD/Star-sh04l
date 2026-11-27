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

def probe(name, size=0x400):
    a=syms.get(name)
    if a is None:
        print("%-28s NOT FOUND"%name); return
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+size),O],capture_output=True,text=True).stdout
    lines=[l.rstrip() for l in out.split('\n')]
    print("=== %s @0x%x ==="%(name,a))
    for l in lines:
        if re.search(r'(sub\tsp|add\tx29, sp, #)', l):
            print("   "+l.strip())
    # copies from user
    for i,l in enumerate(lines):
        if 'copy_from_user' in l and '\tbl\t' in l:
            print("   ---- copy_from_user at "+l.strip())
            for j in range(max(0,i-8),i):
                if lines[j].strip(): print("        "+lines[j].strip())
    print()

for n in ('SyS_perf_event_open','SyS_adjtimex','SyS_clock_adjtime','SyS_setitimer','SyS_rt_sigaction'):
    probe(n)
PY
