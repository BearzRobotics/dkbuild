#!/bin/sh
# The second stage of the ISO checks (the first is tests/iso-check.sh): boot a live ISO from `dkbuild image` in QEMU
# with BIOS and with UEFI, through its own boot loader, and ask the booted system. Needs KVM, qemu-system-x86_64,
# OVMF, xorriso, mkntfs, mke2fs and python3. About 4 GB of memory (6 GB for the -toram boot). Secure Boot, real hardware and installing are NOT
# tested.
#
#   tests/iso-boot.sh out/archive/dkde-devel-cli-YYYYMMDD-HHMM.iso
#
# Boot 1: BIOS, the default entry, with a blank NTFS, ext2 and ext4 disk; the guest script below prints one
# "CHECK ok|FAIL|info" line per check. Boot 2: BIOS, the -toram entry, chosen with the keyboard at the boot menu.
# UEFI (required since 2026-11-28): the default entry UEFI_TRIES times (5) from a SATA CD (-machine q35) and as often
# from a USB stick; every one has to reach a login prompt, and the first is asked more. Then IDE_TRIES times (3) from
# QEMU's IDE CD (-machine pc), reported only: booting UEFI from it is unreliable with dklilo, GRUB and systemd-boot
# alike (2026-11-29), so a failure there alone does not mean the ISO was built wrong.
# Logs and screenshots: work/iso-boot/<iso name>/. The report goes beside the ISO as <iso>.boot.txt.
# Exit status: 0 every check passed, 1 a check failed, 2 the test could not run.
set -u
iso=${1:?usage: tests/iso-boot.sh ISO}
# an ISO path relative to where the script was started, made absolute before the cd
case $iso in /*) ;; *) iso=$PWD/$iso ;; esac
cd "$(dirname "$0")/.." || exit 2
tries=${UEFI_TRIES:-5}
ide_tries=${IDE_TRIES:-3}
# STALL_RETRIES=N (default 0, so a stall is a failed boot): a UEFI boot whose serial output ends before the firmware says
# "BdsDxe: loading" never reached the ISO at all (2026-12-01: QEMU 10.2.1 on the test PC stalls so in a few percent of boots, with any
# ISO; one monitor command wakes it). With N, such a boot is made again, up to N times for the whole run, and counted in the report.
stall_retries=${STALL_RETRIES:-0}
stalls=0
ovmf_code=/usr/share/OVMF/OVMF_CODE_4M.fd
ovmf_vars=/usr/share/OVMF/OVMF_VARS_4M.fd
[ -f "$iso" ] || { echo "no ISO at $iso" >&2; exit 2; }
[ -f "$ovmf_code" ] && [ -f "$ovmf_vars" ] || { echo "needs OVMF ($ovmf_code)" >&2; exit 2; }
for t in qemu-system-x86_64 xorriso mkntfs mke2fs python3; do command -v "$t" >/dev/null || { echo "needs $t" >&2; exit 2; }; done

O=$PWD/work/iso-boot/$(basename "$iso" .iso)
rm -rf "$O"
mkdir -p "$O" || exit 2
report=$O/report
: > "$report"
say() { printf '%s\n' "$*" | tee -a "$report"; }

pid='' reader=''
# shellcheck disable=SC2317  # run by the trap
cleanup() {
    [ -z "$pid" ] || kill "$pid" 2>/dev/null
    [ -z "$reader" ] || kill "$reader" 2>/dev/null
    rm -f "$O/serial.in" "$O/serial.out" "$O/mon" "$O/ntfs.img" "$O/ext2.img" "$O/ext4.img" "$O/script.img" "$O/vars.fd"
}
trap cleanup EXIT
trap 'exit 2' INT TERM

xorriso -osirrox on -indev "$iso" -extract /boot/dklilo.conf "$O/dklilo.conf" >/dev/null 2>&1
[ -s "$O/dklilo.conf" ] || { echo "no boot/dklilo.conf in the ISO" >&2; exit 2; }

# ---- what the booted system is asked --------------------------------------------------------------------------
cat > "$O/guest.sh" <<'GUEST_EOF'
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
sudo /etc/dinit.d/hwclock.sh >/dev/null 2>&1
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
try "ldd" ldd /usr/bin/tree
try "getent" getent passwd root
try "getconf" getconf PAGE_SIZE
try "iconv" sh -c 'echo a | iconv -f UTF-8 -t UTF-16LE >/dev/null'
try "ldconfig" sh -c 'mkdir -p ldc && sudo /usr/sbin/ldconfig -n ldc'
try "scanelf" scanelf --version
try "gdb starts" gdb --version
try "ffmpeg runs (its private ggml is found)" ffmpeg -hide_banner -version
[ -x /usr/bin/dkinstall ] || [ -x /usr/sbin/dkinstall ] && ok "dkinstall is there" || bad "no dkinstall"
# fonts for every script: a character from each of the scripts the Noto set does not cover (CJK) has a font, and fontconfig picks Noto Sans CJK for the languages
try "fonts: Chinese, Japanese and Korean characters have a font" sh -c 'for c in 4e2d 3042 30a2 ac00 3105; do fc-list ":charset=$c" file | grep -q . || { echo "no font for U+$c"; exit 1; }; done'
try "fonts: ja, ko and zh text uses Noto Sans CJK" sh -c 'for l in ja ko zh-cn zh-tw; do fc-match "sans:lang=$l" family | grep -q "Noto Sans CJK" || { echo "$l: $(fc-match "sans:lang=$l" family)"; exit 1; }; done'
# dkconsole (images with console = "dkconsole"): it runs, and tty2-tty6 are started with it while tty1 keeps agetty (2026-12-06)
if [ -x /usr/bin/dkconsole ]; then
    try "dkconsole runs" dkconsole version
    # the package is installed in every image; the text consoles use it only with console = "dkconsole" (2026-12-04: all agetty for now)
    if grep -q "dkconsole --vt" /etc/dinit.d/tty2; then
        try "tty2 to tty6 start dkconsole, tty1 agetty" sh -c 'grep -q "agetty" /etc/dinit.d/tty1 && for n in 2 3 4 5 6; do grep -q "dkconsole --vt $n" /etc/dinit.d/tty$n || exit 1; done'
        # started is not enough: rc2 aborted at start and dinit gave up (2026-12-06), so ask for the running processes and show what they logged
        try "dkconsole is running on tty2 to tty6" sh -c 'sleep 5; for n in 2 3 4 5 6; do sudo dinitctl status tty$n | grep -q "State: STARTED" && pgrep -f "dkconsole --vt $n" >/dev/null || { echo "tty$n:"; sudo dinitctl status tty$n; exit 1; }; done'
        info "dkconsole processes: $(pgrep -af 'dkconsole --vt' | tr '\n' ';')"
        sudo grep -a 'dkconsole\[' /var/log/messages 2>/dev/null | tail -30
    else
        try "every text console runs agetty (dkconsole installed, not used)" sh -c 'for n in 1 2 3 4 5 6; do grep -q "agetty" /etc/dinit.d/tty$n || exit 1; done'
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
try "dkde-compositor loads" dkde-compositor --version
try "dkde-wm loads" dkde-wm --version
try "dkde-xcomp loads" dkde-xcomp --version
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
    info "greetd is not running"
fi
GUEST_EOF
# the script reaches the guest as a raw disk, not typed over the serial line
cp "$O/guest.sh" "$O/script.img"
truncate -s 1M "$O/script.img"
truncate -s 64M "$O/ntfs.img" "$O/ext2.img" "$O/ext4.img"
mkntfs -F -Q -q "$O/ntfs.img" >/dev/null 2>&1 && mke2fs -q -F -t ext2 "$O/ext2.img" && mke2fs -q -F -t ext4 "$O/ext4.img" \
    || { echo "cannot make the test disks" >&2; exit 2; }

# how the ISO is attached: media=cd (QEMU's default CD drive, -machine pc unless the arguments say otherwise) or usb
media='cd'
# start LOG [qemu arguments...]
start() {
    log=$1; shift
    : > "$log"
    rm -f "$O/serial.in" "$O/serial.out" "$O/mon"
    mkfifo "$O/serial.in" "$O/serial.out" || exit 2
    cat "$O/serial.out" >> "$log" & reader=$!
    exec 3<>"$O/serial.in"
    if [ "$media" = usb ]; then
        set -- -device qemu-xhci -drive "if=none,id=usbiso,readonly=on,format=raw,file=$iso" \
            -device usb-storage,drive=usbiso,bootindex=0 "$@"
    else
        set -- -cdrom "$iso" -boot d "$@"
    fi
    qemu-system-x86_64 -name dkbuild-boot-test -accel kvm -cpu host -m "${mem:-4096}" -smp 4 -nic none \
        -vga virtio -display none -serial "pipe:$O/serial" -monitor "unix:$O/mon,server,nowait" -no-reboot "$@" & pid=$!
}
stop() {
    kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pid=''
    exec 3>&-
    kill "$reader" 2>/dev/null; wait "$reader" 2>/dev/null; reader=''
}
# wait_for PATTERN SECONDS
wait_for() {
    t=0
    while [ "$t" -lt "$2" ]; do
        grep -a -q -- "$1" "$log" && return 0
        kill -0 "$pid" 2>/dev/null || return 1
        sleep 1; t=$((t + 1))
    done
    return 1
}
# monitor COMMAND...: each to QEMU's monitor
monitor() {
    python3 -I -c 'import socket,sys,time
c=socket.socket(socket.AF_UNIX); c.connect(sys.argv[1]); time.sleep(0.3); c.recv(4096)
for k in sys.argv[2:]:
    c.sendall((k+"\n").encode()); time.sleep(0.5)
time.sleep(2)' "$O/mon" "$@"
}
login() { sleep 20; printf 'live\r' >&3; sleep 5; printf 'stty -echo\r' >&3; sleep 1; }
plain() { sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g; s/\r//g' "$1" > "$1.txt"; }

say "ISO     $iso"
say "sha256  $(sha256sum "$iso" | cut -d' ' -f1)"
say ""
say "== boot 1: BIOS, the default entry"
disks=''
for d in ntfs ext2 ext4 script; do disks="$disks -drive file=$O/$d.img,format=raw,if=virtio"; done
# shellcheck disable=SC2086  # the drive arguments are words; $O has no spaces
start "$O/boot1.log" $disks
if wait_for 'login:' 300; then
    say "CHECK ok   BIOS boot reached a login prompt"
    login
    sleep 25 # the desktop and the late services
    printf '%s\r' "sudo head -c 1048576 /dev/vdd | tr -d '\\000' > /tmp/g.sh; echo GUEST-''BEGIN; sh /tmp/g.sh 2>&1; echo GUEST-''END" >&3
    wait_for '^GUEST-END' 900 || say "CHECK FAIL the guest script did not finish"
    monitor "screendump $O/boot1.png -f png"
    # what is on the screen after Ctrl+Alt+F1 from a keyboard, and back
    monitor "sendkey ctrl-alt-f1"
    printf 'echo VT-AFTER-KEYS $(sudo fgconsole)\r' >&3; sleep 4
    monitor "screendump $O/boot1-vt1.png -f png"
else
    say "CHECK FAIL no login prompt on the serial console after a BIOS boot"
    monitor "screendump $O/boot1.png -f png"
fi
stop
plain "$O/boot1.log"
sed -n '/^GUEST-BEGIN/,/^GUEST-END/p' "$O/boot1.log.txt" | grep -a '^CHECK' | tee -a "$report"
grep -a -q '^CHECK' "$O/boot1.log.txt" || say "CHECK FAIL the guest reported nothing"
vt=$(grep -a -o '^VT-AFTER-KEYS [0-9]*' "$O/boot1.log.txt" | tail -1)
say "CHECK info after Ctrl+Alt+F1 on the keyboard: ${vt:-no answer}"

say ""
say "== boot 2: the -toram entry, chosen at the boot menu with the keyboard"
# its position among the entries; the default is the first
pos=$(sed -n 's/^ *label *= *//p' "$O/dklilo.conf" | grep -n -- '-toram$' | cut -d: -f1)
if [ -z "$pos" ]; then
    say "CHECK FAIL the boot menu has no -toram entry"
else
    # -toram copies the system into RAM only while 1 GiB would stay free, else it boots from the disc and says so. With
    # an image of 2.7 GiB, 4 GiB was at that limit (2026-11-30: 3 boots of 5 copied), so this boot gets more.
    mem=6144
    start "$O/boot2.log"
    if wait_for 'Booting in' 60; then
        i=1
        while [ "$i" -lt "$pos" ]; do monitor "sendkey down"; i=$((i + 1)); done
        monitor "sendkey ret"
        if wait_for 'login:' 300; then
            say "CHECK ok   the -toram boot reached a login prompt"
            login
            printf '%s\r' 'echo "CMDLINE $(cat /proc/cmdline)"; echo "MEDIUM $(findmnt -rn /run/live/medium | wc -l)"; echo "SR0 $(findmnt -rn -S /dev/sr0 | wc -l)"; echo TWO-'"''"'END' >&3
            wait_for '^TWO-END' 60
        else
            say "CHECK FAIL no login prompt from the -toram entry"
        fi
        monitor "screendump $O/boot2.png -f png"
    else
        say "CHECK FAIL no boot menu on the serial console"
    fi
    stop
    mem=''
    plain "$O/boot2.log"
    if grep -a -q '^CMDLINE .* toram ' "$O/boot2.log.txt"; then say "CHECK ok   the keyboard works at the boot menu: the -toram entry booted"
    else say "CHECK FAIL the booted system is not the -toram entry (keyboard at the boot menu?)"; fi
    if grep -a -q '^SR0 0' "$O/boot2.log.txt"; then say "CHECK ok   with toram the disc is not mounted"
    else say "CHECK FAIL with toram the disc is still mounted, or no answer"; fi
fi

say ""
say "== UEFI (OVMF, Secure Boot off): the default entry"
# uefi_boots NAME COUNT [qemu arguments...]: sets good; the first SATA boot is asked more (log uefi-sata1)
uefi_boots() {
    name=$1; count=$2; shift 2
    good=0
    n=1
    while [ "$n" -le "$count" ]; do
        cp "$ovmf_vars" "$O/vars.fd" || exit 2
        start "$O/uefi-$name$n.log" -drive "if=pflash,format=raw,readonly=on,file=$ovmf_code" -drive "if=pflash,format=raw,file=$O/vars.fd" "$@"
        if wait_for 'login:' 150; then
            good=$((good + 1))
            if [ "$name$n" = sata1 ]; then
                login
                sleep 25
                printf '%s\r' 'test -d /sys/firmware/efi && echo UEFI-''"''"''YES; echo "FAILED-SERVICES $(sudo dinitctl list | grep -cE "^\[ *[{(]? *X")"; echo "GFX $(ps -e -o comm= | grep -cE "^dkde-compositor|^labwc")"; echo THREE-''"''"''END' >&3
                wait_for '^THREE-END' 60
                monitor "screendump $O/uefi.png -f png"
            fi
        elif [ "$stalls" -lt "$stall_retries" ] && ! grep -a -q 'BdsDxe' "$log"; then
            stalls=$((stalls + 1))
            say "CHECK info UEFI $name boot $n: the firmware stalled before the boot entry (nothing of the ISO ran); made again ($stalls of $stall_retries allowed)"
            stop
            continue
        else
            monitor "screendump $O/uefi-$name$n-failed.png -f png"
            why=$(grep -a -o '[^ ]*: IoError' "$log" | head -1)
            say "CHECK info UEFI $name boot $n: no login prompt${why:+ ($why)}"
        fi
        stop
        plain "$O/uefi-$name$n.log"
        n=$((n + 1))
    done
}
media='cd'
uefi_boots sata "$tries" -machine q35
if [ "$good" = "$tries" ]; then say "CHECK ok   UEFI, SATA CD: all $tries boots reached a login prompt"
else say "CHECK FAIL UEFI, SATA CD: only $good of $tries boots reached a login prompt"; fi
media=usb
uefi_boots usb "$tries" -machine q35
if [ "$good" = "$tries" ]; then say "CHECK ok   UEFI, USB stick: all $tries boots reached a login prompt"
else say "CHECK FAIL UEFI, USB stick: only $good of $tries boots reached a login prompt"; fi
media='cd'
if [ "$ide_tries" -gt 0 ]; then
    uefi_boots ide "$ide_tries" -machine pc
    say "CHECK info UEFI, IDE CD (does not count): $good of $ide_tries boots reached a login prompt"
fi
if grep -a -q '^UEFI-YES' "$O/uefi-sata1.log.txt"; then
    say "CHECK ok   UEFI: the system sees the EFI firmware"
    if grep -a -q '^FAILED-SERVICES 0' "$O/uefi-sata1.log.txt"; then say "CHECK ok   UEFI: no service is marked failed"
    else say "CHECK FAIL UEFI: a service failed, or no answer"; fi
    say "CHECK info UEFI: running compositors: $(sed -n 's/^GFX //p' "$O/uefi-sata1.log.txt" | tail -1)"
else
    say "CHECK FAIL UEFI: the first boot did not show a UEFI system"
fi

say ""
say "NOT CHECKED: Secure Boot; real hardware; Wi-Fi, sound and GPUs; installing; logging out and in to the desktop; what the"
say "  screenshots show (look at $O/*.png)."
fails=$(grep -c '^CHECK FAIL' "$report")
if [ "$fails" = 0 ]; then say "RESULT: $(grep -c '^CHECK ok' "$report") boot checks passed."
else say "RESULT: $fails boot check(s) FAILED. Do not hand out this ISO."; fi
cp "$report" "$iso.boot.txt" 2>/dev/null || echo "(could not write $iso.boot.txt)" >&2
[ "$fails" = 0 ]
