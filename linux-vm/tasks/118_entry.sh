set -u
O=$HOME/kbuild/boot
echo "=== el0_svc region ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008083700 --stop-address=0xffffff8008083d80 "$O/kernel.elf" 2>/dev/null \
 | grep -E 'sub\s+sp, sp, #|^ffffff800808|kernel_entry|el0' | head -40
echo
echo "=== look for the 0x140 / 0x100 frame in exception entry ==="
aarch64-linux-gnu-objdump -d --start-address=0xffffff8008080000 --stop-address=0xffffff8008084000 "$O/kernel.elf" 2>/dev/null \
 | grep -nE 'sub\s+sp, sp, #0x1[0-9a-f]0' | head -20
