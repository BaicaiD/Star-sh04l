set -u
O=$HOME/kbuild/boot
python3 - <<'PY'
base=0xffffff8008080000
target=0x1382000
rows=[]
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: a=int(p[0],16)
        except: continue
        rows.append((a,p[2]))
rows.sort()
t=base+target
lo,hi=0,len(rows)-1; ans=None
while lo<=hi:
    m=(lo+hi)//2
    if rows[m][0]<=t: ans=m; lo=m+1
    else: hi=m-1
print("target = 0x%x (text+0x%x)"%(t,target))
for j in range(max(0,ans-3),min(len(rows),ans+6)):
    mark="  <== lock" if j==ans else ""
    print("  0x%x  %-40s%s"%(rows[j][0],rows[j][1],mark))
PY
