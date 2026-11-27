set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
LDS="$K/arch/arm64/kernel/vmlinux.lds.S"
OUT="$HOME/kbuild/out"

cp -n "$LDS" "$LDS.orig" 2>/dev/null || true

python3 - "$LDS" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p).read()

# 1) drop the trailing duplicate ".bss" output section that only holds RTIC
pat = re.compile(r'\n\t\.bss\s*:\s*\{[^\n]*\n\s*RTIC_BSS\s*\n\t\}\n')
if not pat.search(s):
    print("ERROR: trailing .bss block not found"); sys.exit(1)
s = pat.sub('\n', s)

# 2) put the RTIC range inside __bss_start..__bss_stop, before the page tables
anchor = '\tBSS_SECTION(0, 0, 0)\n'
if anchor not in s:
    print("ERROR: BSS_SECTION anchor not found"); sys.exit(1)
block = anchor + """
\t/*
\t * SHARP RTIC block.  It must sit inside __bss_start..__bss_stop so that
\t * head.S actually zeroes it, and it must precede the idmap/swapper page
\t * table reservations that follow.
\t */
\t. = ALIGN(PAGE_SIZE);
\tVMLINUX_SYMBOL(__bss_rtic_start) = .;
\t.bss.rtic : { KEEP(*(.bss.rtic)) }
\t. = ALIGN(PAGE_SIZE);
\tVMLINUX_SYMBOL(__bss_rtic_end) = .;
\tVMLINUX_SYMBOL(__bss_stop) = .;
"""
s = s.replace(anchor, block, 1)
open(p, 'w').write(s)
print("patched OK")
PY

echo
echo "=== verify ==="
grep -n 'RTIC_BSS\|bss_rtic\|BSS_SECTION\|__bss_stop' "$LDS"
echo
echo "=== relink only (no recompile) ==="
cd "$K"
make O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=aarch64-linux-gnu-gcc KCFLAGS=-fcommon -j12 vmlinux 2>&1 | tail -25
