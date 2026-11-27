set -u
cd ~/kbuild
ls -la gdb-multiarch*.deb 2>/dev/null
rm -rf ~/kbuild/tools/gdbm
mkdir -p ~/kbuild/tools/gdbm
dpkg-deb -x gdb-multiarch*.deb ~/kbuild/tools/gdbm 2>&1 | head -5
GD=$HOME/kbuild/tools/gdbm/usr/bin/gdb
ls -la $GD 2>/dev/null || echo "not at usr/bin/gdb"
find ~/kbuild/tools/gdbm -name 'gdb*' -type f 2>/dev/null | head -5
echo "=== test ==="
$GD --version 2>&1 | head -2
