set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== python2/3 present? ==="
command -v python2 python2.7 python3 python 2>/dev/null || echo none
echo
echo "=== control.c: SH_AUDIO blocks ==="
awk '/CONFIG_SH_AUDIO_DRIVER/{p=1} p{print NR": "$0} /#endif.*SH_AUDIO_DRIVER/{p=0}' "$K/sound/core/control.c" | head -80
echo
echo "=== control_compat.c: include area ==="
sed -n '1,45p' "$K/sound/core/control_compat.c"
echo
echo "=== identifiers used in control_compat SH block ==="
awk '/CONFIG_SH_AUDIO_DRIVER/{p=1} p{print NR": "$0} /#endif.*SH_AUDIO_DRIVER/{p=0}' "$K/sound/core/control_compat.c" | head -60
