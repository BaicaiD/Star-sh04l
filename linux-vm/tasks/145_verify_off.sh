set -u
python3 - <<'PY'
base=0xffffff8008080000
want={
 0x259cb80:'INIT_TASK_OFF',
 0x27e7e80:'ROOT_TASK_GROUP_OFF',
 0x2893e40:'SYSCTL_BOOTID_OFF',
 0x25927c0:'NFULNL_LOGGER_OFF',
 0x25926e0:'LOGGERS_0_1_OFF',
}
rows=[]
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: a=int(p[0],16)
        except: continue
        rows.append((a,p[2]))
rows.sort()
def near(t):
    lo,hi=0,len(rows)-1; ans=None
    while lo<=hi:
        m=(lo+hi)//2
        if rows[m][0]<=t: ans=m; lo=m+1
        else: hi=m-1
    if ans is None: return None,0
    a,n=rows[ans]
    return n,t-a
for off,name in sorted(want.items()):
    t=base+off
    n,d=near(t)
    mark='EXACT' if d==0 else 'off+0x%x'%d
    print("%-24s text+0x%07x -> %-32s %s"%(name,off,n,mark))
PY
