set -u
D=/home/ricewine/kbuild/dl/gdb-multiarch_12.1-0ubuntu1~22.04.2_amd64.deb
rm -rf ~/kbuild/tools/gdbm && mkdir -p ~/kbuild/tools/gdbm
dpkg-deb -x "$D" ~/kbuild/tools/gdbm 2>&1 | head -5
GD=$HOME/kbuild/tools/gdbm/usr/bin/gdb
ls -la "$GD" 2>/dev/null || find ~/kbuild/tools/gdbm -name gdb -type f | head
export LD_LIBRARY_PATH=$HOME/kbuild/tools/gdbm/usr/lib/x86_64-linux-gnu:$HOME/kbuild/tools/gdbm/usr/lib
"$GD" --version 2>&1 | head -2
echo "=== arch support ==="
"$GD" -batch -ex 'set architecture aarch64' -ex 'show architecture' 2>&1 | tail -2
