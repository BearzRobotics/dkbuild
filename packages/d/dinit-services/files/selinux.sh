#!/bin/sh
# Loads the SELinux policy at boot (the `selinux` service). Always exits 0: a machine that cannot or should not load a
# policy must still boot.
#
# What it does, in order:
#   - SELINUX=disabled in /etc/selinux/config, or `selinux=0` on the kernel command line: nothing.
#   - the kernel has no SELinux (no "selinux" in /proc/filesystems): nothing.
#   - no policy file under /etc/selinux/$SELINUXTYPE/policy, or no load_policy: nothing (said in the log).
#   - otherwise `load_policy -i` (the initial load: libselinux mounts selinuxfs at /sys/fs/selinux, loads the policy and sets
#     enforcing or permissive from `enforcing=0|1` on the command line, else from SELINUX= in the config).
#
# Limit: dinit is already running when this loads the policy, so it and what it started before stay in the kernel's
# initial context. Services started after the load get their domains by the policy's transitions. Loading the policy in the
# initramfs, before the real init is executed, would label init too (not done yet).

if [ "$1" = start ]; then
    PATH=/usr/bin:/usr/sbin:/bin:/sbin
    say() { echo "selinux: $*"; }

    SELINUX='' SELINUXTYPE=targeted
    # shellcheck disable=SC1091 # KEY=value lines, owned by root
    [ -r /etc/selinux/config ] && . /etc/selinux/config

    case " $(cat /proc/cmdline 2>/dev/null) " in
        *" selinux=0 "*) say "disabled on the kernel command line"; exit 0 ;;
    esac
    if [ "$SELINUX" = disabled ]; then say "SELINUX=disabled in /etc/selinux/config"; exit 0; fi
    if ! grep -qw selinuxfs /proc/filesystems 2>/dev/null; then say "the kernel has no SELinux"; exit 0; fi
    if ! command -v load_policy >/dev/null 2>&1; then say "load_policy is not installed (policycoreutils)"; exit 0; fi
    policy=
    for p in "/etc/selinux/$SELINUXTYPE"/policy/policy.*; do [ -f "$p" ] && policy=$p; done
    if [ -z "$policy" ]; then say "no policy in /etc/selinux/$SELINUXTYPE/policy (is selinux-policy-$SELINUXTYPE installed and set up?)"; exit 0; fi

    if load_policy -i; then
        mode=unknown
        [ -r /sys/fs/selinux/enforce ] && { [ "$(cat /sys/fs/selinux/enforce)" = 1 ] && mode=enforcing || mode=permissive; }
        say "policy $policy loaded, $mode"
    else
        say "load_policy -i failed (status $?); SELinux stays without a policy"
    fi
fi
exit 0
