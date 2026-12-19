#!/bin/sh
# The second stage of the ISO checks (the first is tests/iso-check.sh): boot a live ISO from `dkbuild image` in QEMU
# with BIOS and with UEFI, through its own boot loader, and ask the booted system. Needs KVM, qemu-system-x86_64,
# OVMF, xorriso, mkntfs, mke2fs and python3. About 4 GB of memory (6 GB for the -toram boot). Secure Boot, real hardware and installing are NOT
# tested.
#
#   tests/iso-boot.sh [--profile NAME] out/archive/FenrirOS-v0-dkde-devel-YYYYMMDD-HHMM.iso
#
# Compiler, desktop and server questions depend on the image's profile, taken from its name (tests/iso-profile.sh).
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
wanted_profile=
if [ "${1:-}" = --profile ]; then wanted_profile=${2:?usage: tests/iso-boot.sh [--profile NAME] ISO}; shift 2; fi
iso=${1:?usage: tests/iso-boot.sh [--profile NAME] ISO}
# an ISO path relative to where the script was started, made absolute before the cd
case $iso in /*) ;; *) iso=$PWD/$iso ;; esac
cd "$(dirname "$0")/.." || exit 2
# shellcheck source=tests/iso-profile.sh
. tests/iso-profile.sh
iso_profile "$iso" "$wanted_profile" || exit 2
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
printf 'PROFILE=%s COMPILERS=%s DESKTOP=%s SERVER=%s\n' "$profile" "$compilers" "$desktop" "$server" > "$O/guest.sh"
cat tests/iso-guest.sh >> "$O/guest.sh" || exit 2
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
say "profile $profile"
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
                printf '%s\r' 'test -d /sys/firmware/efi && echo UEFI-''"''"''YES; echo "FAILED-SERVICES $(sudo dinitctl list | grep -cE "^\\[ *[{(]? *X")"; echo "GFX $(ps -e -o comm= | grep -cE "^dkde-compositor|^labwc")"; echo THREE-''"''"''END' >&3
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
