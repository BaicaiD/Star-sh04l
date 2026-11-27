set -u
grep -E 'ASHMEM_.*_OFF|INIT_CRED_OFF|SELINUX_ENFORCING_OFF|KMALLOC_CACHES_OFF' /mnt/target_sh04l.h 2>/dev/null | head -30 || echo "NOFILE"
