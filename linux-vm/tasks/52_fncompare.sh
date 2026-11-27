set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
D="$HOME/kbuild/upstream"
python3 - "$K/kernel/sched/core.c" "$D/kernel_sched_core.c" <<'PY'
import sys, re
def extract(path, sig):
    lines = open(path).read().split('\n')
    start = None
    for i, l in enumerate(lines):
        if l.startswith(sig):
            start = i; break
    if start is None:
        return None
    depth = 0
    out = []
    for l in lines[start:]:
        out.append(l)
        depth += l.count('{') - l.count('}')
        if depth == 0 and len(out) > 2:
            break
    return out

for sig in ['static int __sched_setscheduler(struct task_struct *p,',
            'void rt_mutex_setprio(struct task_struct *p,']:
    a = extract(sys.argv[1], sig)
    b = extract(sys.argv[2], sig)
    print("=== %s ===" % sig)
    if a is None or b is None:
        print("  extract failed", a is None, b is None); continue
    print("  ours %d lines, upstream %d lines" % (len(a), len(b)))
    if a == b:
        print("  IDENTICAL")
    else:
        import difflib
        d = list(difflib.unified_diff([x+'\n' for x in b], [x+'\n' for x in a], 'upstream','sharp', n=2))
        print("  DIFFERENT, diff lines: %d" % len(d))
        for l in d[:60]:
            print("   " + l.rstrip())
    print()
PY
