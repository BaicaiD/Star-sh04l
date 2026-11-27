set pagination off
set confirm off

target remote :1234

break SyS_sched_setattr
continue

set $off  = (unsigned long)&((struct task_struct *)0)->tasks
set $head = (unsigned long)&init_task + $off
set $p    = *(unsigned long *)$head
set $cur  = 0
while $p != $head
  set $t = (struct task_struct *)($p - $off)
  if ((unsigned long)$t->stack <= (unsigned long)$sp) && ((unsigned long)$sp < (unsigned long)$t->stack + 0x4000)
    set $cur = $t
  end
  set $p = *(unsigned long *)$p
end

set $T  = (unsigned long)$cur->stack + 0x4000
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

set ((struct rt_mutex_waiter *)$WB)->task = $cur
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

set $cur->pi_blocked_on = (struct rt_mutex_waiter *)$WB

printf "\n===== planted =====\n"
printf "cur=%p  T=%p  WB=%p  fl=%p  w0=%p\n", $cur, $T, $WB, $fl, $w0
printf "task->pi_blocked_on=%p  waiter->lock=%p  waiter->prio=%d\n", $cur->pi_blocked_on, ((struct rt_mutex_waiter *)$WB)->lock, ((struct rt_mutex_waiter *)$WB)->prio
printf "task->prio=%d\n", $cur->prio

delete 1
break rtmutex.c:474
continue

printf "\n===== at chain entry =====\n"
printf "args: x0=%p x1=%ld x2=%p x3=%p x4=%p x5=%p\n", $x0, $x1, $x2, $x3, $x4, $x5
printf "waiter via x0: %p\n", ((struct task_struct *)$x0)->pi_blocked_on
printf "  its lock      = %p\n", ((struct rt_mutex_waiter *)((struct task_struct *)$x0)->pi_blocked_on)->lock
printf "  x3 (next_lock)= %p\n", $x3
printf "  match? %d\n", ($x3 == (unsigned long)((struct rt_mutex_waiter *)((struct task_struct *)$x0)->pi_blocked_on)->lock)

delete 2
break *0xffffff8008117434
break *0xffffff8008117450
break *0xffffff8008117474
break *0xffffff80081175e4

set $n = 0
while $n < 5
  continue
  set $n = $n + 1
  printf "\n--- hit %d at %p ---\n", $n, $pc
  printf "x21=%p x22=%p x23=%p x28=%p\n", $x21, $x22, $x23, $x28
  si
  printf "  after one step: pc=%p  (out_unlock_pi=0xffffff80081175e4)\n", $pc
end

printf "\n===== end =====\n"
