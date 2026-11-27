set -u
O=$HOME/kbuild/boot
aarch64-linux-gnu-nm -n "$O/kernel.elf" > "$O/device_syms.txt" 2>/dev/null || \
  nm -n "$O/kernel.elf" > "$O/device_syms.txt"
echo "symbols: $(wc -l < "$O/device_syms.txt")"
echo
python3 - "$O/device_syms.txt" <<'PY'
import sys
base = 0xffffff8008080000
target = base + 0x11d66fc
rows = []
for line in open(sys.argv[1]):
    p = line.split()
    if len(p) < 3: continue
    try: a = int(p[0], 16)
    except: continue
    rows.append((a, p[2]))
rows.sort()
def find(t):
    lo, hi = 0, len(rows)-1
    ans = None
    while lo <= hi:
        m = (lo+hi)//2
        if rows[m][0] <= t: ans = m; lo = m+1
        else: hi = m-1
    return ans
print("target = 0x%x  (text+0x11d66fc)" % target)
i = find(target)
if i is None:
    print("not found")
else:
    addr, name = rows[i]
    print("containing symbol: %-40s @ 0x%x  (+0x%x into it)" % (name, addr, target-addr))
    print("\ncontext:")
    for j in range(max(0,i-4), min(len(rows), i+5)):
        mark = "  <== stuck IP" if j == i else ""
        print("  0x%x  %-40s%s" % (rows[j][0], rows[j][1], mark))
print()
for n in ("rt_mutex_adjust_prio_chain","__sched_setscheduler","rt_mutex_adjust_pi",
          "_stext","_etext","__rb_erase_augmented","rb_erase_cached","do_futex"):
    for a,nm in rows:
        if nm == n:
            print("  %-28s = 0x%x   (text+0x%x)" % (n, a, a-base))
            break
PY
