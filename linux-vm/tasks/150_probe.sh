set -u
export PATH="$PATH:/home/ricewine/platform-tools"
P=3570
echo "== pid alive? =="
timeout 10 adb shell "ls -d /proc/$P 2>&1; cat /proc/$P/comm 2>&1; cat /proc/$P/stat 2>&1 | cut -c1-200" 2>&1
echo "== threads =="
timeout 20 adb shell "for t in /proc/$P/task/*; do tid=\$(basename \$t); st=\$(cat \$t/stat 2>/dev/null | sed 's/.*) //' | cut -d' ' -f1); wc=\$(cat \$t/wchan 2>/dev/null); nm=\$(cat \$t/comm 2>/dev/null); echo \"tid=\$tid comm=\$nm state=\$st wchan=\$wc\"; done" 2>&1
echo "== w2 size/mtime =="
timeout 10 adb shell "ls -l /data/local/tmp/w2.log; tail -c 400 /data/local/tmp/w2.log" 2>&1
echo "== loadavg =="
timeout 10 adb shell "cat /proc/loadavg; getenforce; date" 2>&1
echo "== logcat events tail =="
timeout 20 adb logcat -d -b events -t 40 2>&1 | tail -40
