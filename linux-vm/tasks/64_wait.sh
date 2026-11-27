set -u
for i in 1 2 3 4 5 6 7 8; do
  if [ -f "$HOME/kbuild/qemu-build.done" ]; then break; fi
  sleep 30
done
cat "$HOME/kbuild/qemu-build.done" 2>/dev/null || echo "STILL RUNNING"
echo "errors: $(grep -cE 'error:' "$HOME/kbuild/qemu-build.log" 2>/dev/null || echo 0)"
tail -6 "$HOME/kbuild/qemu-build.log" 2>/dev/null
echo
ls -lh "$HOME/kbuild/qemu-out/arch/arm64/boot/Image" "$HOME/kbuild/qemu-out/vmlinux" 2>/dev/null || echo "no Image yet"
