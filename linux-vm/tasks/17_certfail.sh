set -u
OUT="$HOME/kbuild/out"
echo "=== log around certs failure ==="
sed -n '230,270p' "$OUT/build.log"
echo
echo "=== all certs-related lines ==="
grep -n -i 'cert' "$OUT/build.log" | head -30
echo
echo "=== all warnings ==="
grep -n 'warning:' "$OUT/build.log" | head -20
