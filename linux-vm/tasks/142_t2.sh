set -u
KL=$HOME/kbuild/lab
GD=$HOME/kbuild/tools/gdbm/usr/bin/gdb-multiarch
export LD_LIBRARY_PATH=$HOME/kbuild/tools/gdbm/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/gdbm/usr/lib
cat > "$KL/gdb-t2.txt" <<'EOF'
set pagination off
set confirm off
set architecture aarch64
target remote :1234
set $chain = 0xffffff80081173a0
printf "=== +0x100 .. +0x230 : trylock 成功后的路径 ===\n"
disassemble $chain+0x100, $chain+0x230
detach
quit
EOF
timeout 60 "$GD" -q -batch -x "$KL/gdb-t2.txt" "$HOME/kbuild/qemu-out/vmlinux" 2>&1 | grep -viE 'auto-load|safe-path|gdbinit|security|For more|^warning: |^To ' | head -70
