#!/bin/bash
# Boot the lab kernel under QEMU with the gdb stub enabled.
#
#   ./run-qemu.sh            # boots, serial console to stdout
#   ./run-qemu.sh -S         # frozen at reset, waiting for gdb on :1234
#
# No KVM on this host (vmx is not exposed), so this is TCG: expect
# ~10-30s to reach init.
set -eu

LAB=${LAB:-$HOME/kbuild/lab}
Q=${Q:-$HOME/kbuild/tools/qemu/usr/bin/qemu-system-aarch64}
export LD_LIBRARY_PATH=${LD_LIBRARY_PATH:-$HOME/kbuild/tools/qemu/usr/lib/x86_64-linux-gnu}

[ -x "$Q" ] || { echo "missing qemu: $Q"; exit 1; }
[ -f "$LAB/Image" ] || { echo "missing $LAB/Image (run build-lab.sh)"; exit 1; }

QD=${QD:-$HOME/kbuild/tools/qemu/usr/share/qemu}

exec "$Q" \
    -M virt -cpu cortex-a72 -smp 2 -m 1024 \
    -L "$QD" -net none \
    -kernel "$LAB/Image" \
    -initrd "$LAB/initramfs.cpio.gz" \
    -append "console=ttyAMA0 nokaslr" \
    -nographic -s "$@"
