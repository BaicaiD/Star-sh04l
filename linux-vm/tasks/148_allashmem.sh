set -u
python3 - <<'PY'
base=0xffffff8008080000
want={
 0x26e10f8:'ASHMEM_MISC_OFF',
 0x1796b08:'ASHMEM_FOPS_OFF   (target.h 现值)',
 0x1795308:'ashmem_fops       (真实地址)',
 0xce6860 :'ashmem_ioctl',
 0xce7138 :'compat_ashmem_ioctl',
 0xce7188 :'ashmem_mmap',
 0xce72f0 :'ashmem_open',
 0xce7368 :'ashmem_release',
 0xce67a8 :'ashmem_read_iter',
 0xce6700 :'ashmem_llseek',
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
    n,d=near(base+off)
    print("%-28s text+0x%07x -> %-26s %s"%(name,off,str(n),'EXACT' if d==0 else 'off+0x%x'%d))
PY
echo "--- target.h 里所有 ASHMEM 定义 ---"
grep -E 'ASHMEM_.*OFF' /mnt/target_ash.h 2>/dev/null || true
