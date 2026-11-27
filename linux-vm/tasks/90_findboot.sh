set -u
echo "=== /mnt/google 顶层镜像 ==="
ls -lh /mnt/google/*.img /mnt/google/*.bin /mnt/google/*.zip 2>/dev/null | head -20
echo
echo "=== /mnt/google/Sharp ==="
ls -lh /mnt/google/Sharp 2>/dev/null | head -30
echo
echo "=== 其他可能目录 ==="
for d in /mnt/google/Releases1.0 /mnt/google/factory /mnt/google/factory3 /mnt/google/factory-builtin /mnt/google/factory-main; do
  echo "--- $d"
  ls -1 "$d" 2>/dev/null | head -12
done
