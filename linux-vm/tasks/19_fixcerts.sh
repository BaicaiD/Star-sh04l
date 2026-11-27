set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
OUT="$HOME/kbuild/out"
cd "$K" || exit 1

# Sharp points these at AOSP platform keys (build/target/product/security/*)
# which are not shipped in the OSS tarball.  Use a self-generated key instead:
# a rebuild can never carry Sharp's private key anyway.
scripts/config --file "$OUT/.config" \
  --set-str MODULE_SIG_KEY "certs/signing_key.pem" \
  --set-str SYSTEM_TRUSTED_KEYS ""

echo "=== olddefconfig ==="
make O="$OUT" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig 2>&1 | tail -8
echo
echo "=== resulting config ==="
grep -E 'CONFIG_(MODULE_SIG|SYSTEM_TRUSTED)' "$OUT/.config"
