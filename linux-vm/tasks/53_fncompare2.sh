set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
D="$HOME/kbuild/upstream"
python3 - "$K/kernel/sched/core.c" "$D/kernel_sched_core.c" <<'PY'
import sys, difflib
def extract(path, sig):
    lines = open(path).read().split('\n')
    start = next((i for i,l in enumerate(lines) if l.startswith(sig)), None)
    if start is None: return None
    depth, seen, out = 0, False, []
    for l in lines[start:]:
        out.append(l)
        depth += l.count('{') - l.count('}')
        if '{' in l: seen = True
        if seen and depth <= 0 and len(out) > 2:
            break
    return out

sig = 'static int __sched_setscheduler(struct task_struct *p,'
a, b = extract(sys.argv[1], sig), extract(sys.argv[2], sig)
print("ours %d lines, upstream %d lines" % (len(a), len(b)))
if a == b:
    print("IDENTICAL")
else:
    d = list(difflib.unified_diff([x+'\n' for x in b], [x+'\n' for x in a], 'upstream','sharp', n=3))
    print("DIFFERENT, diff lines: %d" % len(d))
    for l in d[:100]:
        print("  " + l.rstrip())
PY
