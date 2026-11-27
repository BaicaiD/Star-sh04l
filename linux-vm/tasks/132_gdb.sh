set -u
KL=$HOME/kbuild/lab
GDB=$(which gdb-multiarch 2>/dev/null || which gdb 2>/dev/null || which aarch64-linux-gnu-gdb 2>/dev/null)
echo "gdb = $GDB"
cat > "$KL/gdb-trace.txt" <<'EOF'
set pagination off
set confirm off
set print pretty off
target remote :1234
set $chain = 0xffffff80081173a0
set $trylk = 0xffffff8008a06e94

# chain+0x710 trylock / chain+0x72c trylock 附近下断点（按 QEMU 内核反汇编）
break *($chain+0x728)
break *($chain+0x748)
commands 1
  printf "\n=== HIT desc_trylock ==="
  info registers x0 x24 x26 x22 x21
  printf "lock(x24) wait_lock = 0x%lx\n", *(unsigned long*)$x24
  printf "lock(x24)+8 rb_root = 0x%lx  +0x10 leftmost=0x%lx  +0x18 owner=0x%lx\n", *(unsigned long*)($x24+8), *(unsigned long*)($x24+16), *(unsigned long*)($x24+24)
  continue
end
commands 2
  printf "\n=== HIT again_trylock ==="
  info registers x0 x24 x26 x22 x21
  printf "lock(x24) wait_lock = 0x%lx\n", *(unsigned long*)$x24
  printf "lock(x24)+8 rb_root = 0x%lx  +0x10 leftmost=0x%lx  +0x18 owner=0x%lx\n", *(unsigned long*)($x24+8), *(unsigned long*)($x24+16), *(unsigned long*)($x24+24)
  continue
end

# 也挂一下函数入口，确认链确实被调用
break *$chain
commands 3
  printf "\n=== chain ENTER: prev_owner=%lx task=%lx task->pi_blocked_on=%lx\n", $x0, $x1, *(unsigned long*)($x1+0x8e8)
  continue
end

continue
EOF
timeout 40 $GDB -q -batch -x "$KL/gdb-trace.txt" "$HOME/kbuild/qemu-out/vmlinux" 2>&1 | head -80
