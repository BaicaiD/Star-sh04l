set -u
OUT="$HOME/kbuild/out"
WAIT="${1:-60}"
sleep "$WAIT"
echo "=== status ==="
if [ -f "$OUT/build.done" ]; then cat "$OUT/build.done"; else echo "RUNNING"; fi
echo "objects built: $(find "$OUT" -name '*.o' | wc -l)"
echo
echo "=== errors ==="
grep -nE 'error:|Error [0-9]+|fatal error|No such file' "$OUT/build.log" | head -25
echo
echo "=== warnings count ==="
grep -c 'warning:' "$OUT/build.log" 2>/dev/null || true
echo
echo "=== tail ==="
tail -12 "$OUT/build.log"
