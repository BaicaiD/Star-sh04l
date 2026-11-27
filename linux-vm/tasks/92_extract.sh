set -u
B=/mnt/google/Sharp/boot_b_4.bin
O=$HOME/kbuild/boot
mkdir -p "$O"
echo "=== extract kernel ==="
dd if="$B" of="$O/kernel.raw" bs=4096 skip=1 count=10210 status=none
ls -lh "$O/kernel.raw"
echo
echo "=== first 64 bytes ==="
od -A d -t x1 -N 64 "$O/kernel.raw"
echo
python3 - "$O/kernel.raw" <<'PY'
import sys, gzip, lz4.frame if False else None
PY
python3 - "$O/kernel.raw" <<'PY'
import sys, struct
p=sys.argv[1]
d=open(p,'rb').read(256)
print("magic:", d[:4].hex())
if d[:2]==b'\x1f\x8b': print("=> gzip")
elif d[:4]==b'\x04\x22\x4d\x18': print("=> lz4")
elif d[:4]==b'\x02\x21\x4c\x18': print("=> lz4 legacy")
elif d[:8]==b'\x27\x05\x19\x56': print("=> zstd?")
else:
    # arm64 Image header
    (code0, code1) = struct.unpack_from('<II', d, 0)
    (text_off,) = struct.unpack_from('<Q', d, 8)
    (img_size,) = struct.unpack_from('<Q', d, 16)
    flags, res2, res3, res4 = struct.unpack_from('<4Q', d, 24)
    print("code0=0x%08x code1=0x%08x text_offset=0x%x image_size=0x%x flags=0x%x"
          % (code0, code1, text_off, img_size, flags))
    print("=> looks like a raw arm64 Image" if img_size>0x1000000 or code0!=0 else "=> unknown")
PY
