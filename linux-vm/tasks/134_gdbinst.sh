set -u
sudo -n true 2>/dev/null && echo "HAS_SUDO" || echo "NO_NOPASSWD_SUDO"
# 尝试无 sudo 安装到本地
if apt-get download gdb-multiarch >/dev/null 2>&1; then
  echo "DOWNLOAD OK"
else
  echo "download failed, trying apt download via workdir"
fi
cd ~/kbuild && apt-get download gdb-multiarch 2>&1 | tail -3
ls ~/kbuild/*.deb 2>/dev/null | head
