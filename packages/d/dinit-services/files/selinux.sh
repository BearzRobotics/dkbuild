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
# Normally the policy is loaded already: dkinitramfs's post-mount hook 50-selinux does it before init runs, so init is in its own domain,
# and this service only reports it. This is the fallback (no initramfs, or a policy installed since): dinit is then already running, so it
# and what it started before stay in the kernel's initial context; services started after the load get their domains by the policy's
# transitions.

PATH=/usr/bin:/usr/sbin:/bin:/sbin
# Nothing relabels the filesystems that are made new at each boot (/dev/null was device_t), so it is done here. Does
# nothing when SELinux is not running or restorecon is missing, and never fails.
relabel() {
    [ -e /sys/fs/selinux/enforce ] && command -v restorecon >/dev/null 2>&1 || return 0
    restorecon -RF "$@" || :
}

# `selinux-dev`: again for /dev once udev has made the device nodes
if [ "$1" = dev ]; then relabel /dev; exit 0; fi

if [ "$1" = start ]; then
    say() { echo "selinux: $*"; }

    SELINUX='' SELINUXTYPE=targeted
    # shellcheck disable=SC1091 # KEY=value lines, owned by root
    [ -r /etc/selinux/config ] && . /etc/selinux/config

    case " $(cat /proc/cmdline 2>/dev/null) " in
        *" selinux=0 "*) say "disabled on the kernel command line"; exit 0 ;;
    esac
    if [ "$SELINUX" = disabled ]; then say "SELINUX=disabled in /etc/selinux/config"; exit 0; fi
    if ! grep -qw selinuxfs /proc/filesystems 2>/dev/null; then say "the kernel has no SELinux"; exit 0; fi
    # loaded already (by the initramfs): a process then has a context of its own; before a load /proc/self/attr/current reads "kernel"
    ctx=$(tr -d '\000' < /proc/self/attr/current 2>/dev/null)
    if [ -n "$ctx" ] && [ "$ctx" != kernel ] && [ -e /sys/fs/selinux/enforce ]; then
        mode=permissive; [ "$(cat /sys/fs/selinux/enforce)" = 1 ] && mode=enforcing
        say "policy already loaded (by the initramfs), $mode"; relabel /dev /run /tmp; exit 0
    fi
    if ! command -v load_policy >/dev/null 2>&1; then say "load_policy is not installed (policycoreutils)"; exit 0; fi
    policy=
    for p in "/etc/selinux/$SELINUXTYPE"/policy/policy.*; do [ -f "$p" ] && policy=$p; done
    if [ -z "$policy" ]; then say "no policy in /etc/selinux/$SELINUXTYPE/policy (is selinux-policy-$SELINUXTYPE installed and set up?)"; exit 0; fi

    if load_policy -i; then
        mode=unknown
        [ -r /sys/fs/selinux/enforce ] && { [ "$(cat /sys/fs/selinux/enforce)" = 1 ] && mode=enforcing || mode=permissive; }
        say "policy $policy loaded, $mode"
        relabel /dev /run /tmp
    else
        say "load_policy -i failed (status $?); SELinux stays without a policy"
    fi
fi
exit 0
