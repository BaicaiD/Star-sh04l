set pagination off
set confirm off
set print pretty off

target remote :1234

break rt_mutex_adjust_prio_chain
continue

printf "\n===== HIT: rt_mutex_adjust_prio_chain =====\n"
info args

printf "\n--- task ---\n"
p task->pid
x/s task->comm

printf "\n--- task->pi_blocked_on (the waiter) ---\n"
set $w = task->pi_blocked_on
p $w
p *$w

printf "\n--- waiter->lock (the rt_mutex) ---\n"
set $l = $w->lock
p $l
p *$l
p $l->wait_lock

printf "\n--- raw rt_mutex memory ---\n"
x/4gx $l

printf "\n--- waiter memory ---\n"
x/10gx $w

printf "\n--- backtrace ---\n"
bt 6

printf "\n===== stopping here on purpose =====\n"
