set -u
K="$HOME/kbuild/src/SH-04L_030000/LINUX/android/kernel/msm-4.14"
echo "=== SNDRV_CTL_IOCTL_HP_STATE / SET_BIAS_MODE / SET_MODE_A2DP defined anywhere? ==="
grep -rn 'SNDRV_CTL_IOCTL_HP_STATE\|SNDRV_CTL_IOCTL_SET_BIAS_MODE\|SNDRV_CTL_IOCTL_SET_MODE_A2DP' "$K" --include='*.h' --include='*.c' | grep -v 'sound/core/control' | head
echo
echo "=== SM8150_NOTIFIER_* defined anywhere? ==="
grep -rn 'SM8150_NOTIFIER' "$K" --include='*.h' --include='*.c' | head
echo
echo "=== struct snd_ctl_elem_hp_state ==="
grep -rn 'snd_ctl_elem_hp_state' "$K" --include='*.h' --include='*.c' | head
echo
echo "=== include/sharp/shaudio_wcd934x_notifier.h ==="
cat "$K/include/sharp/shaudio_wcd934x_notifier.h"
