#!/bin/sh
# Serve the local package repository over HTTP for test machines (read-only, LAN).
#   tests/serve-repo.sh start [ADDRESS] [PORT]   default: this PC's first LAN address, 8080
#   tests/serve-repo.sh stop | status | restart
# The images' test `repositories` line is http://<dev PC address>:8080/x86_64/Packages.adb;
# if this PC's address changes, change that line (tests/release-check.sh fails before 1.0 while it exists).
# Serves the directory the repo/ link of the checkout points to, resolved at start: after a
# tree move or merge, `restart` (a server keeps the old directory open and then lists nothing).
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
state=${XDG_RUNTIME_DIR:-/tmp}/dkbuild-serve-repo
pidfile=$state.pid
# the pidfile's process must still be our http.server (a reused pid is not "running")
running() {
    [ -f "$pidfile" ] || return 1
    pid=$(cat "$pidfile")
    kill -0 "$pid" 2>/dev/null && tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | grep -q 'http.server'
}

start() {
    if running; then echo "already running (pid $(cat "$pidfile"))"; return 0; fi
    addr=${1:-$(hostname -I | awk '{ print $1 }')}
    [ -n "$addr" ] || { echo "error: no LAN address found; give one (it must not serve every interface)" >&2; exit 1; }
    port=${2:-8080}
    dir=$(cd "$here/repo" && pwd -P)
    [ -f "$dir/x86_64/Packages.adb" ] || { echo "error: no $dir/x86_64/Packages.adb" >&2; exit 1; }
    cd "$dir"
    setsid python3 -I -m http.server "$port" --bind "$addr" >"$state.log" 2>&1 < /dev/null &
    echo $! > "$pidfile"
    sleep 1
    running || { echo "error: did not start; see $state.log" >&2; exit 1; }
    echo "serving $dir at http://$addr:$port/x86_64/Packages.adb"
}
stop() {
    if running; then kill "$(cat "$pidfile")"; sleep 1; echo stopped; else echo "not running (started by this script)"; fi
    rm -f "$pidfile"
}
case ${1:-status} in
    start) shift; start "$@" ;;
    stop) stop ;;
    restart) stop; shift; start "$@" ;;
    status) if running; then echo "running (pid $(cat "$pidfile"))"; else echo "not running (started by this script)"; fi ;;
    *) echo "usage: $0 start [ADDRESS] [PORT] | stop | restart | status" >&2; exit 2 ;;
esac
