set -u
cd "$HOME/File" || { echo "no ~/File"; exit 1; }
echo "=== ls -lh ~/File ==="
ls -lh
echo
echo "=== disk ==="
df -h /home | tail -1
echo
echo "=== tarball ==="
stat -c '%n  %s bytes' SH-04L_030000.tar.gz 2>/dev/null || echo "MISSING"
echo
echo "=== indexing tarball (may take a bit) ==="
tar tzf SH-04L_030000.tar.gz > /tmp/tarlist.txt 2>/tmp/tarerr.txt
rc=$?
echo "tar list rc=$rc  entries=$(wc -l < /tmp/tarlist.txt)"
head -5 /tmp/tarerr.txt
echo
echo "=== top-level dirs ==="
awk -F/ '{print $1}' /tmp/tarlist.txt | sort -u | head -20
echo
echo "=== first 30 entries ==="
head -30 /tmp/tarlist.txt
echo
echo "=== kernel-felix-16261946 ==="
ls -lh kernel-felix-16261946 2>/dev/null | head -20
echo
echo "=== stock_defconfig ==="
ls -l stock_defconfig; head -5 stock_defconfig
