set pagination off
set confirm off

target remote :1234

break SyS_sched_setattr
continue

# the syscall's first argument is the target pid
set $vpid = (int)$x0
printf "\n===== SyS_sched_setattr targeting pid %d =====\n", $vpid

# caller (for reference)
set $off  = (unsigned long)&((struct task_struct *)0)->tasks
set $head = (unsigned long)&init_task + $off
set $p    = *(unsigned long *)$head
set $caller = 0
set $vic    = 0
set $seen   = 0
while $p != $head
  set $t = (struct task_struct *)($p - $off)
  set $seen = $seen + 1
  if ((unsigned long)$t->stack <= (unsigned long)$sp) && ((unsigned long)$sp < (unsigned long)$t->stack + 0x4000)
    set $caller = $t
  end
  if $t->pid == $vpid
    set $vic = $t
  end
  set $p = *(unsigned long *)$p
end

printf "walked %d tasks; caller=%p victim=%p\n", $seen, $caller, $vic
if $vic == 0
  printf "victim pid %d not found\n", $vpid
  detach
  quit
end
printf "caller stack=%p   victim stack=%p\n", $caller->stack, $vic->stack

set $T  = (unsigned long)$vic->stack + 0x4000
set $WB = $T - 0x2d0
set $fl = $T - 0x350
set $w0 = $T - 0x280

set $i = 0
while $i < 0x50
  set {unsigned char}($WB + $i) = 0
  set {unsigned char}($w0 + $i) = 0
  set $i = $i + 1
end
set $i = 0
while $i < 0x20
  set {unsigned char}($fl + $i) = 0
  set $i = $i + 1
end

set ((struct rt_mutex_waiter *)$WB)->task = $vic
set ((struct rt_mutex_waiter *)$WB)->lock = (struct rt_mutex *)$fl
set ((struct rt_mutex_waiter *)$WB)->prio = 1
set ((struct rt_mutex_waiter *)$WB)->deadline = 0

set ((struct rt_mutex *)$fl)->waiters.rb_root.rb_node = (struct rb_node *)$w0
set ((struct rt_mutex *)$fl)->waiters.rb_leftmost   = (struct rb_node *)$w0
set ((struct rt_mutex *)$fl)->owner = 0

set ((struct rt_mutex_waiter *)$w0)->tree_entry.__rb_parent_color = 1
set ((struct rt_mutex_waiter *)$w0)->task = (struct task_struct *)&init_task
set ((struct rt_mutex_waiter *)$w0)->lock = (struct rt_mutex *)$fl
set ((struct rt_mutex_waiter *)$w0)->prio = 200

set $vic->pi_blocked_on = (struct rt_mutex_waiter *)$WB

printf "\nplanted on VICTIM stack: T=%p WB=%p fl=%p w0=%p\n", $T, $WB, $fl, $w0
printf "victim->pi_blocked_on=%p  waiter->lock=%p  waiter->prio=%d\n", $vic->pi_blocked_on, ((struct rt_mutex_waiter *)$WB)->lock, ((struct rt_mutex_waiter *)$WB)->prio

delete 1
break rtmutex.c:474
continue

printf "\n===== at chain entry (running on caller stack) =====\n"
printf "chain task arg x0=%p  (victim=%p)\n", $x0, $vic
printf "x3 next_lock = %p\n", $x3
printf "waiter->lock = %p   <-- was %p when planted\n", ((struct rt_mutex_waiter *)$WB)->lock, $fl
printf "waiter->prio = %d   <-- was 1\n", ((struct rt_mutex_waiter *)$WB)->prio
printf "fake lock wait_lock bytes:\n"
x/1gx $fl
