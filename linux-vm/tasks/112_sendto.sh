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

def info(name, size=0x100):
    a=syms.get(name)
    if a is None: return None
    out=subprocess.run(['aarch64-linux-gnu-objdump','-d','--start-address=0x%x'%a,
        '--stop-address=0x%x'%(a+size),O],capture_output=True,text=True).stdout
    lines=[l.rstrip() for l in out.split('\n')]
    frame=0; calls=[]
    for l in lines:
        mm=re.search(r'sub\tsp, sp, #(0x[0-9a-f]+)', l)
        if mm: frame+=int(mm.group(1),16)
        mm=re.search(r'stp\tx29, x30, \[sp, #-(0x[0-9a-f]+)\]!', l)
        if mm: frame+=int(mm.group(1),16)
        mm=re.search(r'\tbl\t[0-9a-f]+ <(\w+)>', l)
        if mm:
            calls.append(mm.group(1))
            if len(calls)>=4: break
    return frame, calls

for n in ('SyS_sendto','__sys_sendto','SyS_sendmsg','__sys_sendmsg','___sys_sendmsg',
          'compat_SyS_sendmsg','compat_sys_sendmsg','compat_SyS_sendto','compat_sys_sendto',
          'SyS_sendmmsg','___sys_sendmmsg','SyS_recvfrom','__sys_recvfrom'):
    r=info(n)
    if r is None:
        print("%-24s not found"%n); continue
    f,c=r
    print("%-24s frame=0x%04x  calls=%s"%(n,f,",".join(c[:3])))
PY
