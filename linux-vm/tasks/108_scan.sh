set -u
python3 - <<'PY'
import subprocess, re, sys
O='/home/ricewine/kbuild/boot/kernel.elf'
syms={}
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: syms[p[2]]=int(p[0],16)
        except: pass

cands=[]
names=[n for n in syms if n.startswith('SyS_')]
print("scanning %d SyS_* symbols..."%len(names))
for n in names:
    a=syms[n]
    try:
        out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
            '--stop-address=0x%x'%(a+0x200),O],capture_output=True,text=True,timeout=20).stdout
    except Exception:
        continue
    lines=[l.rstrip() for l in out.split('\n')]
    m=None
    for l in lines:
        mm=re.search(r'sub\tsp, sp, #(0x[0-9a-f]+)', l)
        if mm: m=int(mm.group(1),16); break
    if m is None: continue
    # find copy_from_user call and the dest add x0, sp, #K / mov x0, sp
    for i,l in enumerate(lines):
        if 'copy_from_user' in l and '\tbl\t' in l:
            K=None; size=None
            for j in range(max(0,i-12), i):
                mm=re.search(r'add\tx0, sp, #(0x[0-9a-f]+)', lines[j])
                if mm: K=int(mm.group(1),16)
                if re.search(r'mov\tx0, sp$', lines[j]): K=0
                mm=re.search(r'mov\tw2, #(0x[0-9a-f]+)', lines[j])
                if mm: size=int(mm.group(1),16)
            if K is None: continue
            depth = 0x140 + m - K
            if 0x250 <= depth <= 0x330:
                cands.append((n, m, K, depth, size))
            break

cands.sort(key=lambda t:t[3])
print("\nframe  n      K      depth  size   name")
for n,m,K,d,s in cands:
    print("0x%04x 0x%04x 0x%04x 0x%04x %s  %s"%(m,K,d,s or 0,n))
print("\ntotal candidates: %d"%len(cands))
PY
