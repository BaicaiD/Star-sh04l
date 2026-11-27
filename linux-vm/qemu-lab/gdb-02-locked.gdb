set pagination off
set confirm off

target remote :1234

break rt_mutex_adjust_prio_chain
continue

printf "\n===== chain entered =====\n"
set $t     = task
set $w     = $t->pi_blocked_on
set $real  = $w->lock
set $owner = (struct task_struct *)((unsigned long)$real->owner & ~7UL)
printf "task=%p waiter=%p lock=%p owner=%p\n", $t, $w, $real, $owner
printf "original wait_lock = "
p $real->wait_lock

# ---- corrupt the real lock's wait_lock into the "locked" state ----
# arm64 4.14 uses a ticket spinlock: { u16 owner; u16 next; }
# unlocked == (owner == next).  Force owner=0, next=1 => permanently locked.
set {unsigned long}$real = 0x00010000
printf "patched  wait_lock = "
p $real->wait_lock

break rtmutex.c:498
continue
printf "\n*** retry hit #1 (normal first pass) ***\n"

continue
printf "\n*** retry hit #2  <-- it looped back: trylock failed ***\n"
bt 2

continue
printf "\n*** retry hit #3  <-- still looping ***\n"

printf "\n===== RESULT: 3 consecutive 'retry' hits with a locked wait_lock =====\n"
printf "===== the tight retry loop is confirmed as the hang mechanism  =====\n"
