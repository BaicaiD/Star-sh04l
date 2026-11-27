set -u
KL=$HOME/kbuild/lab
GD=$HOME/kbuild/tools/gdbm/usr/bin/gdb-multiarch
export LD_LIBRARY_PATH=$HOME/kbuild/tools/gdbm/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/gdbm/usr/lib

cat > "$KL/gdb-live.txt" <<'EOF'
set pagination off
set confirm off
set architecture aarch64
target remote :1234
set $chain = 0xffffff80081173a0
printf "=== kernel text readable? ===\n"
x/4i $chain
printf "\n=== disassemble chain entry..0x120 ===\n"
disassemble $chain, $chain+0x120
detach
quit
EOF
timeout 60 "$GD" -q -batch -x "$KL/gdb-live.txt" "$HOME/kbuild/qemu-out/vmlinux" 2>&1 | grep -viE 'auto-load|safe-path|gdbinit|security protection|For more information|^warning: |^To ' | head -70
