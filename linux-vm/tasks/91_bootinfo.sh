set -u
B=/mnt/google/Sharp/boot_b_4.bin
echo "=== header bytes ==="
od -A d -t x1 -N 64 "$B"
echo
echo "=== magic ascii ==="
dd if="$B" bs=1 count=16 2>/dev/null | od -c | head -2
echo
python3 - "$B" <<'PY'
import struct, sys
p = sys.argv[1]
d = open(p, 'rb').read(4096)
if d[:8] != b'ANDROID!':
    print("not an ANDROID! boot image; first16 =", d[:16])
    sys.exit(0)
(ksize, kaddr, rsize, raddr, ssize, saddr, tags, page, hver,
 osver) = struct.unpack_from('<10I', d, 8)
name = d[48:64].rstrip(b'\0').decode('latin1')
cmdline = d[64:576].rstrip(b'\0').decode('latin1')
print("kernel_size = %d (0x%x)" % (ksize, ksize))
print("ramdisk_size= %d (0x%x)" % (rsize, rsize))
print("page_size   = %d" % page)
print("header_ver  = %d" % hver)
print("os_version  = 0x%x" % osver)
print("name        = %r" % name)
print("cmdline     = %r" % cmdline[:120])
numpages = lambda n: (n + page - 1)//page
off = page * (1 + numpages(ksize))
print("kernel at 0x%x .. 0x%x" % (page, page+ksize))
print("ramdisk at page %d (0x%x)" % (1+numpages(ksize), off))
PY
