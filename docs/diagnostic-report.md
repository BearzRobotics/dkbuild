# Diagnostic report tool (spec, 2026-12-15; not written)

Purpose: help a person write a good issue. **Privacy comes before usefulness**: where the two disagree, privacy wins.

## Rules

1. It runs locally and prints to the screen (or a file the user names). It has **no network code**: it sends nothing, uploads nothing, phones nothing home.
2. **Nothing is collected until it has been shown.** The default run prints what each section would contain and asks; `--yes` is never the default.
3. **Redaction on by default**: host name, user names, IP and MAC addresses, serial numbers, UUIDs, Wi-Fi names, home paths, e-mail addresses. `--raw` turns it off for one section, with a warning.
4. **Sections are opt-in** and can be mixed: `system` (version, kernel, architecture), `hardware` (CPU, memory, disks without serials, graphics), `packages` (versions of the named packages only), `logs` (the last lines of a named service or log), `boot` (the boot log), `network` (interfaces and routes, redacted), `selinux`/`audit` (recent denials).
5. Options narrow it to the project: `--package NAME`, `--service NAME`, `--since TIME`.
6. The output ends with the exact list of what was included and what was removed, so the user can check before pasting it into an issue.
7. No telemetry, no identifiers, no persistent state, no "check for updates".

## Where it lives

A `dksh` script shipped as a `dksysconf` subcommand (`dksysconf report`), so it is on every install and uses the same privilege and redaction code as the rest of dksysconf. Written after a prototype of the redaction works on a real machine.
