# How FenrirOS is meant to work

My first Linux distribution was Slackware 14.0, and my idea of Unix comes from it: a system is something you can read, and the person who runs it is in charge of it. FenrirOS keeps that idea and changes the parts underneath. dinit, musl and apk are not Slackware's choices; they are choices made for the same reason, because each of them is small enough to understand. This page lists the rules that follow from it, so that a change can be judged against them.

## 1. Settings are plain files

What a tool sets is written to a text file, in TOML or an ordinary configuration file, and the file is the only place the setting lives. `dksysconf`, the installer and the package scripts write those files and read them back; they keep nothing about your system anywhere else. You can do everything by hand with a text editor, and a tool must not undo what you wrote. The tools are there for convenience; the files are the system.

## 2. Security is part of the system

A modern system has to defend itself, so this is not something I trim to make the base smaller. Packages are signed and apk refuses what does not match a key. Programs are built with stack protection, full RELRO and position-independent code where they can be. PAM is used system-wide, SELinux is available (and enforcing in the installed system by default), and root file systems can be encrypted. Services ship switched off, with no default passwords. [hardening.md](hardening.md) lists what is built in and what the limits are.

## 3. A small base

`base` is a system that boots, has a text editor, and runs the tools for looking after itself; `base-net` adds DHCP, SSH and an HTTP client. Nothing else belongs in them: no compiler, no desktop, no toolkit libraries, no `-devel` or `-static` packages. Everything else is one `apk add` away, from the same repository.

This is checked, not hoped for. `tests/base-closure.sh` in the source tree installs `base` and `base-net` into an empty root, as a simulation, and compares the result with `tests/base-closure.list`. A package that appears in the base without being in that list fails the check, and so does a list entry that is no longer needed. The list also holds a ceiling for the number of packages and their size. The reasons for the entries that are there on purpose (PAM, SELinux libraries, the network tools) are written next to them. The few that should not be there are in a `[debt]` section, with what removes them.

## 4. The handbook says how it works

Every choice that is not obvious is written down in these pages: where services live, how an update works, what a recovery needs, how the repository is built. If a part of the system is not explained here, that is a gap in the handbook, and I want to hear about it ([reporting.md](reporting.md)).

## 5. Builds are offline, on musl, and every change to upstream is explained

Every package is built without a network. Whatever a build would download (crates, npm packages, submodules, firmware) is a source with a checksum, or is vendored. A recipe must still build the day its upstream site is gone. That is the point of the rule: the whole distribution can be rebuilt from what is stored.

Offline builds and musl make many packages need a change that upstream did not make: a patch for a missing glibc function, a build step that downloaded something, a library the build expected to find. These changes are allowed, and each one is written in the recipe with the reason, followed by a check that fails the build if the change did not take effect. A recipe with many changes is the price of a strict rule, and it is a signal worth watching; it is not a reason to loosen the rule.
