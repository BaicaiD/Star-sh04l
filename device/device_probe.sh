#!/system/bin/sh
# SH-04L 现场信息采集（需 root）
# 用法: adb push device_probe.sh /data/local/tmp/ && adb shell su -c 'sh /data/local/tmp/device_probe.sh'
# 结果: /data/local/tmp/kprobe/  然后 adb pull /data/local/tmp/kprobe

OUT=/data/local/tmp/kprobe
mkdir -p "$OUT"

# 1) kptr_restrict: Android 默认 2，root 下改 0 才能看到真实地址
echo 0 > /proc/sys/kernel/kptr_restrict 2>/dev/null
cat /proc/sys/kernel/kptr_restrict > "$OUT/kptr_restrict.txt" 2>/dev/null

# 2) 版本 / 启动参数（看有没有 nokaslr）
uname -a        > "$OUT/uname.txt" 2>/dev/null
cat /proc/version > "$OUT/version.txt" 2>/dev/null
cat /proc/cmdline > "$OUT/cmdline.txt" 2>/dev/null
getprop ro.build.display.id > "$OUT/build.txt" 2>/dev/null

# 3) 内核配置（IKCONFIG_PROC=y，可直接拿）
zcat /proc/config.gz > "$OUT/config.txt" 2>/dev/null || cp /proc/config.gz "$OUT/config.gz" 2>/dev/null

# 4) 需要的符号（KALLSYMS_ALL=y，数据符号也在）
SYMS='init_task init_cred entry_task __per_cpu_offset root_task_group selinux_enforcing init_nsproxy init_fs init_files init_mm init_pid_ns init_user_ns'
: > "$OUT/syms.txt"
for s in $SYMS; do
    grep -E " $s\$" /proc/kallsyms >> "$OUT/syms.txt" 2>/dev/null
done

# 5) 抽样，确认 kallsyms 是否真的可见
head -3 /proc/kallsyms > "$OUT/kallsyms_head.txt" 2>/dev/null
grep -c '^[0-9a-f]\{16\} ' /proc/kallsyms > "$OUT/kallsyms_nonzero.txt" 2>/dev/null

echo "---- syms ----"
cat "$OUT/syms.txt"
echo "---- kptr_restrict=$(cat "$OUT/kptr_restrict.txt" 2>/dev/null) ----"
echo "---- nonzero kallsyms lines: $(cat "$OUT/kallsyms_nonzero.txt" 2>/dev/null) ----"
echo "output: $OUT"
