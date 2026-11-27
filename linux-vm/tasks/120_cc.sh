set -u
O=$HOME/kbuild/boot
echo "=== chain around 0xba30..0xbab0 ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff800813ba20 --stop-address=0xffffff800813bb00 "$O/kernel.elf" 2>/dev/null | sed -n '6,80p'
echo
echo "=== symbols near text+0x07ae6c / 0x07b4a8 ==="
python3 - <<'PY'
base=0xffffff8008080000
rows=[]
for line in open('/home/ricewine/kbuild/boot/device_syms.txt'):
    p=line.split()
    if len(p)>=3:
        try: a=int(p[0],16)
        except: continue
        rows.append((a,p[2]))
rows.sort()
def near(off):
    t=base+off
    lo,hi=0,len(rows)-1; ans=None
    while lo<=hi:
        m=(lo+hi)//2
        if rows[m][0]<=t: ans=m; lo=m+1
        else: hi=m-1
    if ans is None: return
    a,n=rows[ans]
    print("  text+0x%x -> %s + 0x%x"%(off,n,t-a))
for o in (0x7ae6c,0x7b4a8,0x683cc0,0xbba68,0xbb87c):
    near(o)
PY
