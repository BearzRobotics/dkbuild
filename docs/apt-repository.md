# The apt repository for Ubuntu and Debian

FenrirOS's own command-line tools as `.deb` packages, for people on Ubuntu (26.04 LTS first) or Debian: dksh,
dkconsole, util-core, util-unix and util-terminal. They are static binaries built with Zig for x86-64 with musl, so
one set of packages runs on every release. dkde needs the release's own GTK4 and Wayland libraries and is not
part of it yet.

Status (2027-01-02): the signing key exists; the build script and the repository are being written. Nothing is
published.

## The signing key

apt checks the repository's `InRelease` file against a GPG key. It is made once, on the build server, and lives
beside the apk signing key:

| What | Where |
|---|---|
| the key ring (private key, no passphrase, so the build signs unattended) | `~build/.config/dkbuild/apt-gpg/` (mode 700) |
| the public key, binary form (what users install) | `~build/.config/dkbuild/fenriros-apt.gpg` |
| the backup: private key, public key, revocation certificate, README | `~build/fenriros-apt-key-backup/`, to be copied to the keys flash drive |

- Name: `FenrirOS apt repository`, with no e-mail address (the public key is published, and an address in it
  would be too).
- ed25519, signing only. Fingerprint `0D07 5B0C 59CF 33C8 16A0  04FF F424 7054 160E 9F30`.
- Made 2027-01-02, expires 2030-01-01. An expired key makes `apt update` refuse the repository.

How it was made:

```sh
export GNUPGHOME=$HOME/.config/dkbuild/apt-gpg
mkdir -p "$GNUPGHOME" && chmod 700 "$GNUPGHOME"
gpg --batch --passphrase '' --quick-gen-key "FenrirOS apt repository" ed25519 sign 3y
gpg --export "FenrirOS apt repository" > $HOME/.config/dkbuild/fenriros-apt.gpg
```

### Before it expires

Extend it rather than make a new key: users keep the key they have, and only need the re-exported public key if
their copy has the old date.

```sh
export GNUPGHOME=$HOME/.config/dkbuild/apt-gpg
gpg --quick-set-expire 0D075B0C59CF33C816A004FFF4247054160E9F30 3y
gpg --export "FenrirOS apt repository" > $HOME/.config/dkbuild/fenriros-apt.gpg
```

Then publish the new public key and refresh the backup on the flash drive.

### If the server is lost

Import the private key from the flash drive into a new key ring:

```sh
export GNUPGHOME=$HOME/.config/dkbuild/apt-gpg
mkdir -p "$GNUPGHOME" && chmod 700 "$GNUPGHOME"
gpg --import fenriros-apt-SECRET.asc
```

### If the private key is stolen

Import `fenriros-apt-revocation.rev` (`gpg --import`), make a new key as above, and tell users to replace
`/usr/share/keyrings/fenriros-apt.gpg`. The revocation certificate itself is as sensitive as the key: anyone who
has it can revoke the key.

## Never

- Put the private key or the key ring in an image, a package, the dkbuild tree or the website.
- Sign anything but this repository with it.
