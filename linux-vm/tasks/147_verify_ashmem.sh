set -u
python3 - <<'PY'
base=0xffffff8008080000
want={
 0x25ade40:'INIT_CRED_OFF',
 0x2822308:'SELINUX_ENFORCING_OFF',
 0x26e10f8:'ASHMEM_MISC_OFF',
 0x26e1108:'ASHMEM_MISC_FOPS_OFF (+0x10)',
 0x1796b08:'ASHMEM_FOPS_OFF',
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
    print("%-30s text+0x%07x -> %-28s %s"%(name,off,str(n),'EXACT' if d==0 else 'off+0x%x'%d))
print()
print("--- ashmem 相关符号 ---")
for a,n in rows:
    if 'ashmem' in n.lower() and a>=base:
        print("  0x%x  text+0x%x  %s"%(a,a-base,n))
PY
