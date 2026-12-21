#!/bin/sh
# What tests/iso-boot.sh (and iso-boot.dksh) asks the booted live system. POSIX sh: it runs inside the image, after a
# first line that sets PROFILE, COMPILERS, DESKTOP and SERVER (tests/iso-profile.sh). One "CHECK ok|FAIL|info" line per check.
# The disabled notes are meant: "a && ok || bad" (ok cannot fail), single-quoted code for the sh -c it starts, redirects
# that are the user's on purpose.
# shellcheck disable=SC2154,SC2015,SC2016,SC2024,SC2013,SC2086,SC2009
ok() { echo "CHECK ok   $*"; }
bad() { echo "CHECK FAIL $*"; }
info() { echo "CHECK info $*"; }
try() { n=$1; shift; if out=$("$@" 2>&1); then ok "$n"; else bad "$n"; printf '%s\n' "$out" | tail -15; fi; }
cd /tmp || exit 1
info "build: $(tr '\n' ' ' < /etc/fenriros-image 2>/dev/null)"
[ -s /etc/fenriros-image ] && ok "/etc/fenriros-image is there" || bad "no /etc/fenriros-image"
info "cmdline: $(cat /proc/cmdline)"
info "kernel: $(uname -r)"
dup=$(findmnt -rn -o TARGET | sort | uniq -d)
[ -z "$dup" ] && ok "nothing is mounted twice at one place" || bad "mounted twice: $dup"
sudo test -S /run/dinitctl && ok "/run/dinitctl is a socket" || bad "no /run/dinitctl socket"
sudo dinitctl list > services 2>&1
cat services
if grep -qE '^\[ *[{(]? *X' services; then bad "a service failed"; for f in $(sed -n 's/^\[ *[{(]\? *X[^]]*\] *\([^ ]*\).*/\1/p' services); do echo "--- failed service $f"; sudo dinitctl status $f 2>&1 | head -12; sudo grep -aiE "$f" /var/log/messages 2>/dev/null | tail -6; sudo tail -5 /var/log/$f.log 2>/dev/null; done; else ok "no service is marked failed"; fi
for s in udevd syslogd dbus elogind; do
    grep -E "\] $s( |\$)" services | grep -q '+' && ok "service $s is up" || bad "service $s is not up"
done
sudo dinitctl status hwclock | grep -q 'State: STARTED' && ok "hwclock started" || bad "hwclock did not start"
sudo date -s '2001-01-01 00:00:00' >/dev/null
sudo /usr/lib/dinit.d/hwclock.sh >/dev/null 2>&1
case $(date +%Y) in 2001) bad "hwclock.sh did not set the clock from the RTC" ;; *) ok "hwclock.sh sets the clock from the RTC" ;; esac
n=$(lsmod | sed 1d | wc -l)
[ "$n" -gt 0 ] && ok "$n kernel modules are loaded" || bad "lsmod is empty"
try "modprobe btrfs" sudo modprobe btrfs
# the shell's own, not a child's: gawk, for one, ignores SIGPIPE itself
sig=$(sed -n 's/^SigIgn:[^0-9a-f]*//p' /proc/$$/status)
if [ $((0x$sig & 0x1000)) -eq 0 ]; then ok "SIGPIPE is not ignored"
else
    bad "SIGPIPE is ignored (SigIgn $sig)"
    q=$$
    while [ "$q" -gt 0 ]; do
        info "  ancestor $q $(cat /proc/$q/comm): $(sudo awk '/^SigIgn/ { print $2 }' /proc/$q/status)"
        q=$(awk '/^PPid/ { print $2 }' /proc/$q/status)
    done
fi

i=0
for fs in ntfs ext2 ext4; do
    dev=/dev/vd$(echo abc | cut -c$((i + 1))); i=$((i + 1))
    sudo mkdir -p /mnt/$fs
    if out=$(sudo mount "$dev" /mnt/$fs 2>&1) && echo hi | sudo tee /mnt/$fs/f >/dev/null && sudo umount /mnt/$fs; then
        ok "mount without -t, write and unmount: $fs"
    else bad "mounting $fs: $out"; sudo umount /mnt/$fs 2>/dev/null; fi
done

if [ $COMPILERS = yes ]; then
printf '#include <stdio.h>\n#include <math.h>\nint main(int c,char**v){(void)v;printf("%%f\\n",sqrt((double)c+1));return 0;}\n' > h.c
printf '#include <iostream>\n#include <string>\n#include <stdexcept>\nint main(){try{throw std::runtime_error("x");}catch(std::exception&e){std::cout<<std::string("c++ ")+e.what()<<"\\n";}}\n' > p.cpp
printf 'fn main(){println!("rust");}\n' > r.rs
printf 'pub fn main() void { @import("std").debug.print("zig\\n", .{}); }\n' > z.zig
try "C (cc -lm)" sh -c 'cc h.c -o h -lm && ./h'
try "C static" sh -c 'cc -static h.c -o hs -lm && ./hs'
try "C with clang" sh -c 'clang h.c -o hc -lm && ./hc'
try "C with gcc-16" sh -c 'gcc-16 h.c -o hg -lm && ./hg'
try "C++ (c++), with an exception" sh -c 'c++ p.cpp -o p && ./p'
try "C++ static" sh -c 'c++ -static p.cpp -o ps && ./ps'
try "C++ with g++-16 (libstdc++ is found at run time)" sh -c 'g++-16 p.cpp -o pg && ./pg'
try "Rust (rustc)" sh -c 'rustc r.rs -o r && ./r'
try "Rust (cargo)" sh -c 'cargo new --quiet --vcs none cg && cd cg && cargo run --offline --quiet'
try "Zig" sh -c 'zig build-exe z.zig && ./z'
try "CMake" sh -c 'mkdir -p cm && cp h.c cm/ && cd cm && printf "cmake_minimum_required(VERSION 3.20)\nproject(h C)\nadd_executable(h h.c)\ntarget_link_libraries(h m)\n" > CMakeLists.txt && cmake -B b >/dev/null && cmake --build b >/dev/null && b/h'
try "tree" tree --version
printf '.text\n.globl _start\n_start:\n mov $60,%%eax\n xor %%edi,%%edi\n syscall\n' > a.s
try "assemble with clang, link with plain ld" sh -c 'clang -c a.s -o a.o && ld a.o -o a.out && ./a.out'
try "gdb starts" gdb --version
fi
try "ldd" ldd /usr/bin/apk
try "getent" getent passwd root
try "getconf" getconf PAGE_SIZE
try "iconv" sh -c 'echo a | iconv -f UTF-8 -t UTF-16LE >/dev/null'
try "ldconfig" sh -c 'mkdir -p ldc && sudo /usr/sbin/ldconfig -n ldc'
try "scanelf" scanelf --version
try "ffmpeg runs (its private ggml is found)" ffmpeg -hide_banner -version
[ -x /usr/bin/dkinstall ] || [ -x /usr/sbin/dkinstall ] && ok "dkinstall is there" || bad "no dkinstall"
if [ $DESKTOP = yes ]; then
# fonts for every script: a character from each of the scripts the Noto set does not cover (CJK) has a font, and fontconfig picks Noto Sans CJK for the languages
try "fonts: Chinese, Japanese and Korean characters have a font" sh -c 'for c in 4e2d 3042 30a2 ac00 3105; do fc-list ":charset=$c" file | grep -q . || { echo "no font for U+$c"; exit 1; }; done'
try "fonts: ja, ko and zh text uses Noto Sans CJK" sh -c 'for l in ja ko zh-cn zh-tw; do fc-match "sans:lang=$l" family | grep -q "Noto Sans CJK" || { echo "$l: $(fc-match "sans:lang=$l" family)"; exit 1; }; done'
fi
# dkconsole (images with console = "dkconsole"): it runs, and tty2-tty6 are started with it while tty1 keeps agetty (2026-12-06)
if [ -x /usr/bin/dkconsole ]; then
    try "dkconsole runs" dkconsole version
    # the package is installed in every image; the text consoles use it only with console = "dkconsole" (2026-12-04: all agetty for now)
    if [ -L /etc/dinit.d/boot.d/dktty2 ]; then
        try "tty2 to tty6 are given to dkconsole, tty1 to agetty" sh -c 'grep -q "agetty" /usr/lib/dinit.d/tty1 && for n in 2 3 4 5 6; do [ -L /etc/dinit.d/boot.d/dktty$n ] && [ ! -e /etc/dinit.d/boot.d/tty$n ] || exit 1; done'
        # a dkconsole that crashes at start shows as a service that is not started, or no process
        try "dkconsole is running on tty2 to tty6" sh -c 'sleep 5; for n in 2 3 4 5 6; do sudo dinitctl status dktty$n | grep -q "State: STARTED" && pgrep -f "dkconsole --vt $n" >/dev/null || { echo "dktty$n:"; sudo dinitctl status dktty$n; exit 1; }; done'
        info "dkconsole processes: $(pgrep -af 'dkconsole --vt' | tr '\n' ';')"
        sudo grep -a 'dkconsole\[' /var/log/messages 2>/dev/null | tail -30
    else
        try "every text console runs agetty (dkconsole installed, not used)" sh -c 'for n in 1 2 3 4 5 6; do grep -q "agetty" /usr/lib/dinit.d/tty$n || exit 1; done'
    fi
fi
# tmux and GNU screen: start a detached session, type into it, read the screen back, list it (detached), kill it (2026-12-06)
if [ -x /usr/bin/tmux ]; then
    try "tmux: detached session runs a command, send-keys and capture-pane work" sh -c '
        export TERM=xterm-256color
        tmux -f /dev/null -L smoke new-session -d -s t -x 80 -y 24 sh || exit 1
        tmux -L smoke send-keys -t t "echo tmux-\$((6*7))" Enter
        n=0; while [ $n -lt 20 ]; do tmux -L smoke capture-pane -p -t t | grep -v echo | grep -q "tmux-42" && break; n=$((n+1)); sleep 0.25; done
        tmux -L smoke capture-pane -p -t t | grep -v echo | grep -q "tmux-42" || { tmux -L smoke capture-pane -p -t t; exit 1; }
        tmux -L smoke list-sessions | grep -q "^t:" || exit 1
        tmux -L smoke kill-server'
fi
if [ -x /usr/bin/screen ]; then
    try "screen: detached session runs a command, stuff and hardcopy work" sh -c '
        export TERM=xterm-256color SCREENDIR=/tmp/screen-smoke
        mkdir -p -m 700 "$SCREENDIR"
        screen -dmS smoke sh || exit 1
        sleep 1
        screen -S smoke -X stuff "echo screen-\$((6*7))
"
        n=0; while [ $n -lt 20 ]; do screen -S smoke -X hardcopy /tmp/screen-smoke.txt; grep -v echo /tmp/screen-smoke.txt | grep -q "screen-42" 2>/dev/null && break; n=$((n+1)); sleep 0.25; done
        grep -v echo /tmp/screen-smoke.txt | grep -q "screen-42" || { cat /tmp/screen-smoke.txt; exit 1; }
        screen -ls | grep -q "smoke" || exit 1
        screen -S smoke -X quit'
fi
# flatpak (dkde-devel only): it runs, and Flathub is the default remote
if [ -x /usr/bin/flatpak ]; then try "flatpak runs, Flathub is the default remote" sh -c 'flatpak --version && grep -q "dl.flathub.org" /etc/flatpak/remotes.d/flathub.flatpakrepo'; fi
if [ $DESKTOP = yes ]; then
    try "dkde-compositor loads" dkde-compositor --version
    try "dkde-wm loads" dkde-wm --version
    try "dkde-xcomp loads" dkde-xcomp --version
fi
if [ $SERVER = yes ]; then
    for s in firewalld fail2ban auditd; do
        grep -E "\] $s( |\$)" services | grep -q '+' && ok "service $s is up" || bad "service $s is not up"
    done
    pgrep -x sshd >/dev/null && bad "sshd runs before anyone set it up" || ok "sshd is not running"
fi
try "man finds a page (dkman)" sh -c 'man -w ls && man ls | grep -q .'
{ seq 100000 | grep . 2>pipe.err | head -n1; } >/dev/null
if [ -s pipe.err ]; then bad "broken pipe: $(head -n1 pipe.err)"; else ok "a broken pipe is quiet"; fi
# every program and library in the usual places can load what it is linked against
n=0
: > missing.libs
for f in /usr/bin/* /usr/sbin/* /usr/lib/*.so*; do
    [ -f "$f" ] && [ ! -L "$f" ] || continue
    [ "$(head -c 4 "$f" 2>/dev/null | tail -c 3)" = ELF ] || continue
    n=$((n + 1))
    /usr/lib/libc.so --list "$f" 2>&1 | grep 'Error loading shared library' | sed "s|^|$f: |" >> missing.libs
done
info "$n programs and libraries checked for their libraries"
if [ "$n" -lt 500 ]; then bad "the library check looked at only $n files"
elif [ -s missing.libs ]; then
    bad "$(cut -d: -f1 missing.libs | sort -u | wc -l) programs or libraries cannot load a library"
    sed 's/^\([^:]*\): Error loading shared library \([^:]*\):.*/\2 \1/' missing.libs | awk '{ n[$1]++; e[$1] = $2 } END { for (l in n) print "CHECK info   missing " l " (" n[l] " files, e.g. " e[l] ")" }' | sort
else ok "every program and library finds its libraries"; fi
info "graphical processes: $(ps -e -o user=,comm= | grep -iE 'greetd|greeter|dkde|labwc|Xorg|Xwayland' | awk '{print $1 ":" $2}' | sort | uniq -c | tr '\n' ' ')"
info "active console: $(sudo fgconsole 2>/dev/null)"
if grep -E '\] greetd( |$)' services | grep -q '+'; then
    ps -e -o comm= | grep -qE '^dkde-compositor|^labwc' && ok "a Wayland compositor is running" || bad "greetd is up but no compositor runs"
    ps -e -o comm= | grep -qE '^dkde-panel' && ok "the dkde panel is running" || info "no process named dkde-panel"
    from=$(sudo fgconsole)
    sudo chvt 1; sleep 2; one=$(sudo fgconsole); sudo chvt "$from"; sleep 3
    [ "$one" = 1 ] && [ "$(sudo fgconsole)" = "$from" ] && ok "chvt 1 and back to console $from" || bad "console switching with chvt"
    ps -e -o comm= | grep -qE '^dkde-compositor|^labwc' && ok "the compositor survived the console switch" || bad "the compositor died on a console switch"
    for f in "$HOME/.local/state/dkde/session.log" /tmp/dkde-greeter-*.log; do
        sudo test -s "$f" && { echo "---- $f"; sudo tail -25 "$f"; }
    done
else
    case $PROFILE in desktop*) bad "greetd is not running" ;; *) info "greetd is not running" ;; esac
fi
