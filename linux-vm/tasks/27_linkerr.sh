set -u
OUT="$HOME/kbuild/out"
echo "=== first dangerous relocation lines ==="
grep -n 'dangerous relocation' "$OUT/build.log" | head -3
echo "total: $(grep -c 'dangerous relocation' "$OUT/build.log")"
echo
echo "=== context before them ==="
L=$(grep -n 'dangerous relocation' "$OUT/build.log" | head -1 | cut -d: -f1)
sed -n "$((L-40)),$((L+2))p" "$OUT/build.log"
echo
echo "=== undefined / multiple definition ==="
grep -nE 'undefined reference|multiple definition|relocation .* can not|relocation truncated' "$OUT/build.log" | head -20
echo
echo "=== vmlinux link invocation context ==="
grep -n 'LD      vmlinux' "$OUT/build.log" | head
