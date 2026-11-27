set -u
G=$HOME/kbuild/tools/gdb/usr/bin/gdb-multiarch
V=$HOME/kbuild/qemu-out/vmlinux
echo "=== disassemble /m rt_mutex_adjust_prio_chain (first 120 lines) ==="
"$G" -batch -nx -q "$V" -ex 'disassemble /m rt_mutex_adjust_prio_chain' 2>/dev/null \
  | grep -nE 'rtmutex\.c|b\.|bl |cbz|cbnz|tbz|tbnz' | head -80
