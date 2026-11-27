set pagination off
set confirm off

target remote :1234

break SyS_sched_setattr
continue

# victim = PID 1, plant level-3 fake state on its stack
set $off  = (unsigned long)&((struct task_struct *)0)->tasks
set $head = (unsigned long)&init_task + $off
set $p    = *(unsigned long *)$head
set $vic  = 0
while $p != $head
  set $t = (struct task_struct *)($p - $off)
  if $t->pid == 1
    set $vic = $t
  end
  set $p = *(unsigned long *)$p
end
if $vic == 0
  printf "pid 1 not found\n"
  detach
  quit
end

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
set ((struct rt_mutex *)$fl)->owner = (struct task_struct *)((unsigned long)&init_task | 1)

set ((struct rt_mutex_waiter *)$w0)->tree_entry.__rb_parent_color = 1
set ((struct rt_mutex_waiter *)$w0)->task = (struct task_struct *)&init_task
set ((struct rt_mutex_waiter *)$w0)->lock = (struct rt_mutex *)$fl
set ((struct rt_mutex_waiter *)$w0)->prio = 200
set ((struct rt_mutex_waiter *)$w0)->deadline = 0

set $vic->pi_blocked_on = (struct rt_mutex_waiter *)$WB

printf "\n===== planted level 3 on PID 1 stack =====\n"
printf "T=%p WB=%p fl=%p w0=%p\n", $T, $WB, $fl, $w0
printf "waiter->lock=%p  w0.prio=%d  fl.owner=%p\n", ((struct rt_mutex_waiter *)$WB)->lock, ((struct rt_mutex_waiter *)$w0)->prio, ((struct rt_mutex *)$fl)->owner

delete 1

break rtmutex.c:474
break rtmutex.c:585
break rtmutex.c:600
break rtmutex.c:723
break rtmutex.c:791

set $n = 0
while $n < 7
  continue
  set $n = $n + 1
  printf "\n--- stop %d at %p ---\n", $n, $pc
  bt 1
  printf "waiter->lock now = %p\n", ((struct rt_mutex_waiter *)$WB)->lock
end

printf "\n===== end of trace =====\n"
