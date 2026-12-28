# Reporting a problem

A good report says what you did, what you expected, what happened, and what machine it happened on. `dkreport` collects the last part for you and takes out what identifies you.

```sh
sudo apk add dkreport          # already there on the dkde-devel ISO
dkreport                       # the simple report: system and hardware, shown once, asked once
dkreport --package base        # the same, with the version of a package you name
dkreport --list                # what each section collects; collects nothing
sudo dkreport --advanced --sections boot,selinux,desktop --out report.txt
```

- It runs on your machine and prints. It has no network code: it sends nothing and phones nothing home.
- **It checks that this is FenrirOS.** `ID=fenriros` in `/etc/os-release` and the `base-files` package installed. On another system it warns and asks before it goes on, and the report says so on its last lines.
- **Simple by default.** `dkreport` reports the system and the hardware (and the packages and services you name with `--package` and `--service`). It shows the whole report and asks once. `--advanced` offers every section below, one question for each; naming sections with `--sections` means `--advanced`.
- **Nothing goes in until you have seen it.** What goes in is shown, already redacted, and you answer yes or no. `--yes` (include everything) is never the default.
- Taken out of every section: the host name, user names, IP and MAC addresses, UUIDs, e-mail addresses, Wi-Fi names, serial numbers and home folders. `--raw SECTION` turns that off for one section, after a warning.
- Never collected: passwords, keys, your files, browser data, command history, environment variables.
- The report ends with what was included and how much of each kind was removed. Read it before you paste it: a redaction can miss a name that is part of a longer word.

Sections (`system` and `hardware` are the simple report; the rest need `--advanced`): `system`, `hardware`, `storage`, `graphics`, `packages`, `services`, `logs`, `boot`, `network`, `desktop` (the DKDE session logs), `selinux`. The kernel messages and the audit log need root. `man dkreport` has every option.

Put the report in the issue (the templates ask for it) and say what you did before the problem. The specification, with what is not done yet, is `docs/diagnostic-report.md` in the dkbuild tree.

## Checking that packages work: dktest

Before you report that a program does not start, `dktest` can say why. It tests the packages installed on this machine and changes nothing: it uses no network and runs no test as root unless
you run it as root.

```sh
sudo apk add dktest
dktest                       # every installed package
dktest newsboat mpv          # only these
dktest --profile server      # the packages of a profile: base, dev, desktop, server
dktest -v newsboat           # also what passed, warnings and skipped tests
```

For every package it checks that each program and library finds the libraries and symbols it needs, that each script names an interpreter that is installed, that each link leads somewhere, and
that each pkg-config file resolves. Some packages also have tests of their own (for example, that clang compiles and runs a small C program). A failure names the file and the reason, for example:

```
FAILED: newsboat generic: libraries
        /usr/bin/newsboat: Error loading shared library libstfl.so.0: No such file or directory
```

Put that output in your report: it usually names the package to fix. Exit status 0 means everything passed, 1 that something failed. `man dktest` has every option and how to write tests of your
own (in `/etc/dktest/tests.d`).

A run of `dktest` over every package of the repository, on a test machine in December 2026, found over thirty such faults (missing library links, scripts that asked for `python`, links that led
nowhere); they are fixed in the recipes, and the packages are replaced as the build server rebuilds them.
