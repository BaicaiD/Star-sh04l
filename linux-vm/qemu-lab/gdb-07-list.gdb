set pagination off
set confirm off
target remote :1234
break SyS_sched_setattr
continue
set $vpid = (int)$x0
printf "target pid = %d\n", $vpid
set $off  = (unsigned long)&((struct task_struct *)0)->tasks
set $head = (unsigned long)&init_task + $off
set $p    = *(unsigned long *)$head
set $n    = 0
while $p != $head
  set $t = (struct task_struct *)($p - $off)
  printf "  [%2d] pid=%d tgid=%d state=%ld ", $n, $t->pid, $t->tgid, $t->state
  x/s $t->comm
  set $n = $n + 1
  set $p = *(unsigned long *)$p
  if $n > 45
    loop_break
  end
end
printf "total %d\n", $n
