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

def frame(name):
    a=syms.get(name)
    if a is None: return None
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+0x60),O],capture_output=True,text=True).stdout
    tot=0
    for l in out.split('\n'):
        mm=re.search(r'sub\tsp, sp, #(0x[0-9a-f]+)', l)
        if mm: tot+=int(mm.group(1),16)
        mm=re.search(r'stp\tx29, x30, \[sp, #-(0x[0-9a-f]+)\]!', l)
        if mm: tot+=int(mm.group(1),16)
        if '\tbl\t' in l: break
    return tot

targets=[n for n in syms if re.match(r'^(SyS_)?(p?writev|p?readv|pwritev64|preadv64|compat_sys_writev|compat_sys_readv|SyS_pwritev|SyS_preadv|SyS_pwritev2|SyS_preadv2)', n)]
targets += [n for n in syms if 'writev' in n or 'readv' in n]
targets=sorted(set(targets))
print("%-34s %-8s %-10s"%("symbol","frame","iovstack depth"))
for n in targets:
    f=frame(n)
    if f is None: continue
    if f<=0: continue
    # only wrappers that call vfs_*writev (frame counted up to first bl)
    depth = 0x200 + f
    mark = "  <== 覆盖 waiter" if 0x2b0 <= depth <= 0x330 else ""
    print("%-34s 0x%04x   0x%04x%s"%(n,f,depth,mark))
PY
