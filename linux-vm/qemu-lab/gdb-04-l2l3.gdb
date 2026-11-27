set pagination off
set confirm off

target remote :1234

break SyS_sched_setattr
continue

# resolve current via the task list (gdb has no sp_el0)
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

printf "\n===== replicating level %d =====\n", $mode
printf "T=%p  WB=%p  fl=%p  w0=%p\n", $T, $WB, $fl, $w0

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
if $mode >= 3
  set ((struct rt_mutex *)$fl)->owner = (struct task_struct *)((unsigned long)&init_task | 1)
else
  set ((struct rt_mutex *)$fl)->owner = 0
end

set ((struct rt_mutex_waiter *)$w0)->tree_entry.__rb_parent_color = 1
set ((struct rt_mutex_waiter *)$w0)->tree_entry.rb_right = 0
set ((struct rt_mutex_waiter *)$w0)->tree_entry.rb_left  = 0
set ((struct rt_mutex_waiter *)$w0)->pi_tree_entry.__rb_parent_color = (unsigned long)$cur
set ((struct rt_mutex_waiter *)$w0)->pi_tree_entry.rb_right = 0
set ((struct rt_mutex_waiter *)$w0)->pi_tree_entry.rb_left  = 0
set ((struct rt_mutex_waiter *)$w0)->task = (struct task_struct *)&init_task
set ((struct rt_mutex_waiter *)$w0)->lock = (struct rt_mutex *)$fl
set ((struct rt_mutex_waiter *)$w0)->prio = 200
set ((struct rt_mutex_waiter *)$w0)->deadline = 0

set $cur->pi_blocked_on = (struct rt_mutex_waiter *)$WB

printf "planted. fake lock bytes:\n"
x/1gx $fl
printf "waiter->lock=%p  w0.prio=%d  fl.owner=%p\n", ((struct rt_mutex_waiter *)$WB)->lock, ((struct rt_mutex_waiter *)$w0)->prio, ((struct rt_mutex *)$fl)->owner

delete 1

break rtmutex.c:470
break rtmutex.c:498
break rtmutex.c:716
break rtmutex.c:790
break rtmutex.c:792

set $n = 0
while $n < 6
  continue
  set $n = $n + 1
  printf "\n--- stop %d ---\n", $n
  bt 1
end

printf "\n===== end of trace =====\n"
