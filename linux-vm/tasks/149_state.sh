set -u
export PATH="$PATH:/home/ricewine/platform-tools:/home/ricewine/Android/Sdk/platform-tools"
echo "== adb =="
command -v adb || true
adb devices 2>&1 | tail -5
echo "== ls tmp =="
timeout 20 adb shell 'ls -l /data/local/tmp/ 2>/dev/null | tail -40' 2>&1
echo "== w2 tail =="
timeout 30 adb shell 'tail -n 80 /data/local/tmp/w2.log 2>/dev/null' 2>&1
echo "== procs =="
timeout 20 adb shell 'ps -A 2>/dev/null | grep -E "glA|ghostlock|glB" ' 2>&1
echo "== load =="
timeout 10 adb shell 'cat /proc/loadavg; getenforce' 2>&1
