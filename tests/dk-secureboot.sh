#!/bin/sh
# Tests of packages/d/dk-secureboot/files/dk-secureboot with the real sbsign and sbverify, a test key and a scratch directory: no root, no firmware. Run: sh tests/dk-secureboot.sh
set -u
cd "$(dirname "$0")/.." || exit 1
DS=$(pwd)/packages/d/dk-secureboot/files/dk-secureboot
SRC=${SB_TEST_PE:-/usr/lib/shim/shimx64.nx.efi}   # any PE/COFF file that is not signed by our test key
[ -r "$SRC" ] || { echo "skip: no PE file to sign ($SRC; set SB_TEST_PE)"; exit 0; }
command -v sbsign >/dev/null 2>&1 && command -v sbattach >/dev/null 2>&1 && command -v sbverify >/dev/null 2>&1 && command -v openssl >/dev/null 2>&1 || { echo "skip: sbsigntools and openssl are needed"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/dk-secureboot-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=$((fail + 1)); }
mkdir -p "$T/boot" "$T/ev"
# the distribution's PE file carries a signature: take it off, so the base file is unsigned
cp "$SRC" "$T/base.efi"; sbattach --remove "$T/base.efi" >/dev/null 2>&1; SRC=$T/base.efi
sbverify --list "$SRC" 2>&1 | grep -q "No signature table present" || { echo "skip: could not make an unsigned PE file"; exit 0; }
openssl req -new -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=dk-secureboot test/" -keyout "$T/db.key" -out "$T/db.pem" 2>/dev/null
openssl req -new -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=other/" -keyout "$T/o.key" -out "$T/o.pem" 2>/dev/null
cp "$SRC" "$T/boot/vmlinuz-7.3-FenrirOS"
cp "$SRC" "$T/boot/vmlinuz-7.3-FenrirOS-gaming"
cp "$SRC" "$T/boot/other.efi"
sbsign --key "$T/o.key" --cert "$T/o.pem" --output "$T/boot/vmlinuz-6.18-FenrirOS" "$SRC" >/dev/null 2>&1
printf 'KEY=%s\nCERT=%s\nFILES="%s/boot/vmlinuz-*"\n' "$T/db.key" "$T/db.pem" "$T" > "$T/conf"
export DK_SB_CONF=$T/conf DK_SB_EFIVARS=$T/ev

# status, before: three kernels not ours
out=$(sh "$DS" status); echo "$out" | grep -q "^none	.*vmlinuz-7.3-FenrirOS$" && echo "$out" | grep -q "^other	.*vmlinuz-6.18-FenrirOS$" && ok "status: none and other told apart" || bad "status: $out"
sh "$DS" check >/dev/null && bad "check passes with unsigned kernels" || ok "check fails while kernels are not ours"

# the hook does nothing while SIGN=no
sh "$DS" hook; cmp -s "$SRC" "$T/boot/vmlinuz-7.3-FenrirOS" && ok "hook with SIGN=no changes nothing" || bad "hook signed with SIGN=no"

# the hook with SIGN=yes signs all three, even the one with another key, and leaves other.efi (not in FILES)
echo 'SIGN=yes' >> "$T/conf"
sh "$DS" hook >/dev/null 2>&1; rc=$?
[ $rc -eq 0 ] && sh "$DS" check >/dev/null && ok "hook with SIGN=yes signs every kernel of FILES" || bad "hook with SIGN=yes (rc=$rc)"
cmp -s "$SRC" "$T/boot/other.efi" && ok "a file outside FILES is left alone" || bad "other.efi changed"
sbverify --cert "$T/db.pem" "$T/boot/vmlinuz-7.3-FenrirOS-gaming" >/dev/null 2>&1 && ok "the signature verifies with the machine's certificate" || bad "signature does not verify"
[ "$(stat -c %a "$T/boot/vmlinuz-7.3-FenrirOS")" = 644 ] && ok "mode 644" || bad "mode is $(stat -c %a "$T/boot/vmlinuz-7.3-FenrirOS")"
ls "$T"/boot/*.signing.* >/dev/null 2>&1 && bad "a temporary file is left" || ok "no temporary file left"

# a second run: already ours, nothing re-signed
sum1=$(cksum < "$T/boot/vmlinuz-7.3-FenrirOS"); sh "$DS" sign >/dev/null; sum2=$(cksum < "$T/boot/vmlinuz-7.3-FenrirOS")
[ "$sum1" = "$sum2" ] && ok "signing twice leaves the file as it was" || bad "second run changed the file"

# a hard link made by kernel-keep before the upgrade keeps the old content
cp "$SRC" "$T/boot/vmlinuz-7.4-FenrirOS"; ln "$T/boot/vmlinuz-7.4-FenrirOS" "$T/linked"
sh "$DS" sign >/dev/null; cmp -s "$SRC" "$T/linked" && ok "a hard link to the unsigned kernel stays unsigned (kernel-keep's copy is not touched)" || bad "hard link changed"

# a missing key: sign fails with a message, the hook still exits 0
cp "$SRC" "$T/boot/vmlinuz-7.5-FenrirOS"; rm "$T/db.key"
sh "$DS" sign >/dev/null 2>"$T/err"; rc=$?
[ $rc -ne 0 ] && grep -q "no key" "$T/err" && ok "sign without a key fails and says so" || bad "sign without a key (rc=$rc)"
sh "$DS" hook >/dev/null 2>&1; [ $? -eq 0 ] && ok "the hook never fails an upgrade" || bad "hook failed"

# Secure Boot state from the firmware's variables (4 attribute bytes, then the value)
printf '\007\000\000\000\001' > "$T/ev/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c"
printf '\007\000\000\000\000' > "$T/ev/SetupMode-8be4df61-93ca-11d2-aa0d-00e098032b8c"
sh "$DS" status | head -n 1 | grep -q "Secure Boot: on   Setup mode: off" && ok "status reads SecureBoot and SetupMode" || bad "state: $(sh "$DS" status | head -n 1)"
echo; [ "$fail" -eq 0 ] && echo "all passed" || echo "$fail failed"
exit "$fail"
