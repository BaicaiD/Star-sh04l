#!/system/bin/sh
cd /data/local/tmp || exit 1
rm -f m5.log poll.txt
./glA > m5.log 2>&1 </dev/null &
P=$!
echo "START pid=$P" > poll.txt
i=0
while [ $i -lt 40 ]; do
  sleep 1
  i=$((i+1))
  if [ -d /proc/$P ]; then
    echo "T=$i ALIVE" >> poll.txt
  else
    echo "T=$i GONE" >> poll.txt
    break
  fi
done
echo "POLL_END" >> poll.txt
