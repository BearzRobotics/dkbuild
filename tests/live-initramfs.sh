#!/bin/sh
# The live initramfs of this tree against a built ISO: made with files/mkimage from the ISO's own programs, then booted with the
# ISO's kernel and command line, the ISO as a disc, a USB stick, a file on a disk, and copied to RAM.
#
#   sh tests/live-initramfs.sh ISO
#
# Needs xorriso, unsquashfs, qemu-system-x86_64, mke2fs, cpio, zstd.
set -u
iso=${1:?usage: live-initramfs.sh ISO}
cd "$(dirname "$0")/.." || exit 1
[ -f "$iso" ] || { echo "no ISO: $iso" >&2; exit 2; }
iso=$(realpath "$iso")
W=$(pwd)/work/live-initramfs-test
rm -rf "$W"; mkdir -p "$W"
fail=0
ok() { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=$((fail + 1)); }

xorriso -osirrox on -indev "$iso" -extract /live/rootfs.sfs "$W/rootfs.sfs" -extract /live/build.id "$W/build.id" -extract /boot/vmlinuz "$W/vmlinuz" > /dev/null 2>&1
[ -s "$W/rootfs.sfs" ] && [ -s "$W/vmlinuz" ] || { echo "the ISO lacks live/rootfs.sfs or boot/vmlinuz" >&2; exit 2; }
chmod u+rw "$W/rootfs.sfs" "$W/vmlinuz" "$W/build.id"
unsquashfs -no-xattrs -q -f -d "$W/root" "$W/rootfs.sfs" usr/lib usr/bin usr/sbin usr/share/terminfo > /dev/null 2>&1
chmod -R u+rwX "$W/root"
label=$(dd if="$iso" bs=1 skip=32808 count=32 2> /dev/null | tr -d '\000' | sed 's/ *$//')
build=$(cat "$W/build.id")
if sh packages/l/live-initramfs/files/mkimage "$W/root" "$(pwd)/packages/l/live-initramfs/files" "$W/initrd.img"; then ok "mkimage wrote an image ($(wc -c < "$W/initrd.img") bytes)"; else bad mkimage; exit 1; fi

accel="-accel tcg"; [ -r /dev/kvm ] && [ -w /dev/kvm ] && accel="-accel kvm -cpu host"
base="root=live:LABEL=$label fenriros.build=$build console=ttyS0 panic=-1"
# run NAME 'APPEND' 'DRIVES' PATTERN WHAT: waits for PATTERN on the serial line, then stops the machine
run() {
    name=$1; append=$2; drives=$3; pattern=$4; what=$5
    : > "$W/$name.log"
    # shellcheck disable=SC2086
    qemu-system-x86_64 $accel -m 6144 -smp 2 -display none -monitor none -no-reboot -serial "file:$W/$name.log" \
        -kernel "$W/vmlinuz" -initrd "$W/initrd.img" -append "$append" $drives > /dev/null 2>&1 &
    q=$!
    i=0
    while [ "$i" -lt 150 ] && ! grep -aq -- "$pattern" "$W/$name.log"; do sleep 1; i=$((i + 1)); done
    kill "$q" 2> /dev/null; wait "$q" 2> /dev/null
    if grep -aq -- "$pattern" "$W/$name.log"; then ok "$what"; else bad "$what (see $W/$name.log)"; tail -n 8 "$W/$name.log" | sed 's/^/        /'; fi
}
CD="-drive file=$iso,media=cdrom,readonly=on"
run cd "$base" "$CD" "login:" "a live boot from a disc reaches the login prompt"
run usb "$base" "-device qemu-xhci -drive file=$iso,if=none,id=u0,format=raw,readonly=on -device usb-storage,drive=u0" "login:" "from a USB stick"
run toram "$base toram" "$CD" "toram: done" "toram copies the system to RAM"
mkdir -p "$W/disk"; cp "$iso" "$W/disk/fenriros.iso"
mke2fs -q -t ext4 -d "$W/disk" "$W/disk.img" 6G
run isofile "$base" "-drive file=$W/disk.img,if=virtio,format=raw" "from the file /fenriros.iso" "an .iso file on a disk (Ventoy and the like)"
run isofile-up "$base" "-drive file=$W/disk.img,if=virtio,format=raw,snapshot=on" "login:" "... and it reaches the login prompt"
run wrong "root=/dev/ram0 ro console=ttyS0" "$CD" "mount it on /newroot" "an installed system's command line: the explanation and a shell"
run nodisc "$base" "" "no disc or .iso file labelled" "no disc: the reason"
rm -rf "$W/disk" "$W/disk.img" "$W/rootfs.sfs"
echo; [ "$fail" -eq 0 ] && echo "all live initramfs tests passed" || echo "$fail live initramfs test(s) FAILED"
exit "$fail"
