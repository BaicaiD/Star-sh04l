set pagination off
set confirm off

target remote :1234

break SyS_sched_setattr
continue

# victim is always PID 1
set $off  = (unsigned long)&((struct task_struct *)0)->tasks
set $head = (unsigned long)&init_task + $off
set $p    = *(unsigned long *)$head
set $vic  = 0
set $n    = 0
while $p != $head
  set $t = (struct task_struct *)($p - $off)
  set $n = $n + 1
  if $t->pid == 1
    set $vic = $t
  end
  set $p = *(unsigned long *)$p
end

printf "\nwalked %d tasks, victim=%p\n", $n, $vic
if $vic == 0
  printf "pid 1 not found\n"
  detach
  quit
end

printf "victim comm="
x/s $vic->comm
printf "victim stack=%p  (caller sp=%p)\n", $vic->stack, $sp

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

printf "\nplanted on PID 1 stack: T=%p WB=%p fl=%p\n", $T, $WB, $fl
printf "waiter->lock = %p  prio=%d\n", ((struct rt_mutex_waiter *)$WB)->lock, ((struct rt_mutex_waiter *)$WB)->prio

delete 1
break rtmutex.c:474
continue

printf "\n===== chain entry (running on the CALLER's stack) =====\n"
printf "current sp=%p   victim stack=%p\n", $sp, $vic->stack
printf "task arg x0=%p  victim=%p  same? %d\n", $x0, $vic, ($x0 == (unsigned long)$vic)
printf "x3 next_lock  = %p\n", $x3
printf "waiter->lock  = %p   (planted %p)\n", ((struct rt_mutex_waiter *)$WB)->lock, $fl
printf "waiter->prio  = %d   (planted 1)\n", ((struct rt_mutex_waiter *)$WB)->prio
printf "SURVIVED = %d\n", (((struct rt_mutex_waiter *)$WB)->lock == (unsigned long)$fl)
printf "fake lock bytes:\n"
x/1gx $fl
