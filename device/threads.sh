#!/system/bin/sh
cd /data/local/tmp || exit 1
rm -f m6.log th.txt
./glA > m6.log 2>&1 </dev/null &
P=$!
sleep 10
echo "pid=$P" > th.txt
for t in /proc/$P/task/*; do
  tid=$(basename $t)
  st=$(cat $t/stat 2>/dev/null | sed 's/.*) //' | cut -d' ' -f1)
  wc=$(cat $t/wchan 2>/dev/null)
  nm=$(cat $t/comm 2>/dev/null)
  echo "tid=$tid comm=$nm state=$st wchan=$wc" >> th.txt
done
echo "--- log tail ---" >> th.txt
tail -n 4 m6.log >> th.txt
