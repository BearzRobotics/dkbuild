#!/bin/sh
# Loads the kernel modules listed in /etc/modules (a name and its options per line) and in the modules-load.d directories
# (a name per line), where packages put theirs. A file in /etc/modules-load.d replaces the one of the same name in
# /run/modules-load.d or /usr/lib/modules-load.d; a link to /dev/null there switches it off. A module that cannot be
# loaded is reported and does not fail the boot.

[ "$1" = start ] || { echo "Usage: $0 {start}"; exit 1; }

# a kernel without module support
[ -e /proc/modules ] || exit 0

dirs='/etc/modules-load.d /run/modules-load.d /usr/lib/modules-load.d'

load() {
    [ -r "$1" ] || return 0
    module=''
    while read -r module args || [ -n "$module" ]; do
        case "$module" in
            "" | "#"* | ";"*) continue ;;
        esac
        # shellcheck disable=SC2086 # the options are separate words
        modprobe "$module" $args > /dev/null
    done < "$1"
}

names=$(for d in $dirs; do
    for f in "$d"/*.conf; do
        if [ -e "$f" ] || [ -L "$f" ]; then echo "${f##*/}"; fi
    done
done | sort -u)

# the lists hold names and options, never file patterns
set -f

load /etc/modules
for n in $names; do
    for d in $dirs; do
        if [ -e "$d/$n" ] || [ -L "$d/$n" ]; then
            load "$d/$n"
            break
        fi
    done
done
exit 0
