# Diagnostic report tool (spec, 2026-12-15; prototype: contrib/diagnostic-report.dksh)

Purpose: help a person write a good issue. **Privacy comes before usefulness**: where the two disagree, privacy wins.

## Rules

1. It runs locally and prints to the screen (or a file the user names). It has **no network code**: it sends nothing, uploads nothing, phones nothing home.
2. **Nothing is collected until it has been shown.** The default run is simple (system and hardware, plus the packages and services named): it prints the whole report and asks once. `--advanced` offers every section, one question each; `--yes` is never the default.
3. **Redaction on by default**: host name, user names, IP and MAC addresses, serial numbers, UUIDs, Wi-Fi names, home paths, e-mail addresses. `--raw` turns it off for one section, with a warning.
4. **Sections are opt-in** and can be mixed: `system` (version, kernel, architecture), `hardware` (CPU, memory, disks without serials, graphics), `packages` (versions of the named packages only), `logs` (the last lines of a named service or log), `boot` (the boot log), `network` (interfaces and routes, redacted), `selinux`/`audit` (recent denials).
5. Options narrow it to the project: `--package NAME`, `--service NAME`, `--since TIME`.
6. The output ends with the exact list of what was included and what was removed, so the user can check before pasting it into an issue.
7. No telemetry, no identifiers, no persistent state, no "check for updates".

## Where it lives

A `dksh` script shipped as a `dksysconf` subcommand (`dksysconf report`), so it is on every install and uses the same privilege and redaction code as the rest of dksysconf. Written after a prototype of the redaction works on a real machine.

## Prototype (2026-12-15)

`packages/d/dkreport/files/dkreport` (package `dkreport`; `contrib/diagnostic-report.dksh` links to it) is the prototype, a dksh script of its own until the redaction has been tried on real machines; then it moves into dksysconf as `dksysconf report`.
It has the sections `system`, `hardware`, `packages`, `logs`, `boot`, `network` and `selinux` (audit denials). Each section is shown, already redacted, and asked about; `--yes` is opt-in; `--raw SECTION` turns
redaction off for one section after a warning and a second question; `--out FILE` writes a 0600 file; the report ends with what was included, how many of each kind were removed, and what is never collected.
dksh's regular expressions have no lookaround, so the matching is done with a boundary character and a function (a clock time and `::1` are kept, a kernel release such as 6.18.58.1-microsoft is not an address).
Known gaps: `--since` applies to the boot section only; `logs` reads /var/log (a dinit service's own log location is not known to it yet); user and host names are taken from /etc/passwd (uid 1000 and up),
/etc/hostname and `id -un`; a name that is also an ordinary word (a user called `test`) is replaced everywhere it stands alone. Tested on Ubuntu with dksh 0.16.0-alpha.1 only; not yet on FenrirOS, WSL or as root.
