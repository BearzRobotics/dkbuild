#!/bin/sh
# Makes FenrirOS's Secure Boot keys. Run it yourself, in your own terminal: openssl asks for the passphrases and
# nothing else sees them. Two RSA-2048 keys:
#   the CA        its certificate is what a computer's firmware is given to trust; it only signs signing certificates
#   the signing   signs boot loaders and kernels; issued by the CA, so it can be replaced without new enrollment
# Private keys (encrypted) go beside the package signing key, in ~/.config/dkbuild/, outside git. Public
# certificates go in keys/secureboot/ (PEM .crt for the signing tools, DER .cer for firmware menus).
# SB_PRIVATE_DIR and SB_PUBLIC_DIR change the two places. Existing files are never replaced.
set -eu
umask 077
cd "$(dirname "$0")/.."
private=${SB_PRIVATE_DIR:-$HOME/.config/dkbuild}
public=${SB_PUBLIC_DIR:-$PWD/keys/secureboot}
ca_name="FenrirOS Secure Boot CA 2026"
sign_name="FenrirOS Secure Boot Signing 2026"
ca_days=7300   # 20 years
sign_days=1825 # 5 years

command -v openssl >/dev/null || { echo "openssl is needed" >&2; exit 1; }
for f in "$private/secureboot-ca.key" "$private/secureboot-signing.key" "$public/secureboot-ca.crt" \
    "$public/secureboot-ca.cer" "$public/secureboot-signing.crt" "$public/secureboot-signing.cer"; do
    if [ -e "$f" ]; then echo "$f already exists: nothing was changed" >&2; exit 1; fi
done
mkdir -p "$private" "$public"
# everything is made here and moved into place only when all of it worked
work=$(mktemp -d "$private/.secureboot.XXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM HUP

cat > "$work/openssl.cnf" <<CNF
[req]
distinguished_name = dn
prompt = no
[dn]
CN = unused
[ca]
basicConstraints = critical, CA:TRUE, pathlen:0
keyUsage = critical, keyCertSign, cRLSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always
[signing]
basicConstraints = critical, CA:FALSE
keyUsage = critical, digitalSignature
extendedKeyUsage = codeSigning
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always
CNF

# a mistyped passphrase asks again for that step, up to five times, instead of starting over
retry() {
    n=1
    until "$@"; do
        if [ "$n" -ge 5 ]; then echo "giving up after $n tries: nothing was saved" >&2; exit 1; fi
        n=$((n + 1))
        echo
        echo "That did not work (the entries differ, are shorter than 4 characters, or the passphrase is wrong)."
        echo "Try this step again, or press Ctrl+C to stop."
    done
}

newkey() { openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -aes-256-cbc -out "$1"; }

echo
echo "1 of 4: choose a passphrase for the CA key (asked twice). Keep it somewhere safe: it cannot be recovered."
retry newkey "$work/secureboot-ca.key"
echo
echo "2 of 4: enter the CA passphrase again, to make the CA certificate."
retry openssl req -new -x509 -sha256 -days "$ca_days" -config "$work/openssl.cnf" -extensions ca -subj "/CN=$ca_name" \
    -key "$work/secureboot-ca.key" -out "$work/secureboot-ca.crt"
echo
echo "3 of 4: choose a DIFFERENT passphrase for the signing key (asked twice, then once more)."
retry newkey "$work/secureboot-signing.key"
retry openssl req -new -sha256 -config "$work/openssl.cnf" -subj "/CN=$sign_name" \
    -key "$work/secureboot-signing.key" -out "$work/signing.csr"
echo
echo "4 of 4: enter the CA passphrase, to issue the signing certificate."
retry openssl x509 -req -sha256 -days "$sign_days" -in "$work/signing.csr" -CA "$work/secureboot-ca.crt" \
    -CAkey "$work/secureboot-ca.key" -set_serial "0x$(openssl rand -hex 16)" \
    -extfile "$work/openssl.cnf" -extensions signing -out "$work/secureboot-signing.crt"

openssl verify -CAfile "$work/secureboot-ca.crt" "$work/secureboot-signing.crt" >/dev/null
openssl x509 -in "$work/secureboot-ca.crt" -outform DER -out "$work/secureboot-ca.cer"
openssl x509 -in "$work/secureboot-signing.crt" -outform DER -out "$work/secureboot-signing.cer"

for k in ca signing; do
    mv "$work/secureboot-$k.key" "$private/"
    chmod 600 "$private/secureboot-$k.key"
    for e in crt cer; do
        mv "$work/secureboot-$k.$e" "$public/"
        chmod 644 "$public/secureboot-$k.$e"
    done
done
chmod 755 "$public"

echo
echo "Made."
echo "  private (encrypted, back these up, never commit them): $private/secureboot-ca.key, secureboot-signing.key"
echo "  public: $public"
for k in ca signing; do openssl x509 -in "$public/secureboot-$k.crt" -noout -subject -enddate -fingerprint -sha256; done
