set pagination off
set confirm off

target remote :1234

break SyS_sched_setattr
continue

# ---- find `current` without sp_el0: the task whose stack range holds $sp ----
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

printf "\n===== inside SyS_sched_setattr =====\n"
printf "current=%p  ", $cur
x/s $cur->comm

set $sp0  = (unsigned long)$sp
set $base = $sp0 - 0x2000
printf "sp0=%p  fill window=[%p,%p)  task->stack=%p\n", $sp0, $base, $sp0, $cur->stack

# mark the free part of the stack with a recognisable pattern
set $i = 0
while $i < 0x2000
  set {unsigned long}($base + $i) = 0xAAAAAAAAAAAAAAAA
  set $i = $i + 8
end

# plant a fake waiter + fake rt_mutex deep in the stack (BYTE addressing!)
set $w = (unsigned long)($base + 0x400)
set $l = (unsigned long)($base + 0x200)

set $i = 0
while $i < 0x50
  set {unsigned char}($w + $i) = 0
  set $i = $i + 1
end
set $i = 0
while $i < 0x20
  set {unsigned char}($l + $i) = 0
  set $i = $i + 1
end

set ((struct rt_mutex_waiter *)$w)->task = $cur
set ((struct rt_mutex_waiter *)$w)->lock = (struct rt_mutex *)$l
set ((struct rt_mutex_waiter *)$w)->prio = 120
set ((struct rt_mutex *)$l)->waiters.rb_leftmost = (struct rb_node *)$w
set ((struct rt_mutex *)$l)->owner = 0
set $cur->pi_blocked_on = (struct rt_mutex_waiter *)$w
printf "fake waiter=%p  fake lock=%p\n", $w, $l
printf "fake wait_lock before: "
p ((struct rt_mutex *)$l)->wait_lock

# stop right on the trylock
break rtmutex.c:585
continue

printf "\n===== at the trylock =====\n"
printf "sp=%p  (delta from sp0 = 0x%lx)\n", $sp, $sp0 - (unsigned long)$sp
printf "raw wait_lock bytes: "
x/1gx $l
printf "decoded wait_lock: "
p ((struct rt_mutex *)$l)->wait_lock

# line 591 == just after the trylock failure block: hitting it proves it passed
break rtmutex.c:591
continue

printf "\n===== RESULT =====\n"
printf "reached line 591 => raw_spin_trylock SUCCEEDED with the fake zeroed lock\n"
printf "sp=%p\n", $sp
