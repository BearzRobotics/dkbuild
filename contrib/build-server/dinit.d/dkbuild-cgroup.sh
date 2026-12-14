#!/bin/sh
# Create or remove the cgroup /dkbuild (cgroups v2 only) for the dkbuild-cgroup service.
set -eu
cg=/sys/fs/cgroup/dkbuild
MEMORY_MAX=
# shellcheck source=/dev/null
[ -f /etc/dkbuild/cgroup.conf ] && . /etc/dkbuild/cgroup.conf
case ${1:-} in
start)
    [ -f /sys/fs/cgroup/cgroup.controllers ] || { echo "dkbuild-cgroup: no cgroups v2 at /sys/fs/cgroup" >&2; exit 1; }
    grep -qw memory /sys/fs/cgroup/cgroup.controllers || { echo "dkbuild-cgroup: the memory controller is not available" >&2; exit 1; }
    # the controller is switched on for the children of the root group; fine when it already is
    echo +memory > /sys/fs/cgroup/cgroup.subtree_control 2> /dev/null || :
    mkdir -p "$cg"
    # no memory.oom.group: the kernel kills one process, not every process of the group
    echo "${MEMORY_MAX:-max}" > "$cg/memory.max"
    echo "dkbuild-cgroup: $cg, memory.max ${MEMORY_MAX:-max}"
    ;;
stop)
    # cgroup.kill (Linux 5.14) ends every process left in the group; then the group can go
    [ -d "$cg" ] || exit 0
    echo 1 > "$cg/cgroup.kill" 2> /dev/null || :
    i=0
    while [ -s "$cg/cgroup.procs" ] && [ "$i" -lt 20 ]; do sleep 0.5; i=$((i + 1)); done
    rmdir "$cg" 2> /dev/null || :
    ;;
*)
    echo "usage: dkbuild-cgroup.sh start|stop" >&2
    exit 2
    ;;
esac
