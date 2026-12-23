# Reporting a problem

A good report says what you did, what you expected, what happened, and what machine it happened on. `dkreport` collects the last part for you and takes out what identifies you.

```sh
sudo apk add dkreport          # already there on the dkde-devel ISO
dkreport --list                # what each section collects; collects nothing
dkreport --sections system,packages --package base --package dksysconf
sudo dkreport --sections boot,selinux,desktop --out report.txt
```

- It runs on your machine and prints. It has no network code: it sends nothing and phones nothing home.
- **It checks that this is FenrirOS.** `ID=fenriros` in `/etc/os-release` and the `base-files` package installed. On another system it warns and asks before it goes on, and the report says so on its last lines.
- **Nothing goes in until you have seen it.** Each section is shown, already redacted, and you answer yes or no. `--yes` (include everything) is never the default.
- Taken out of every section: the host name, user names, IP and MAC addresses, UUIDs, e-mail addresses, Wi-Fi names, serial numbers and home folders. `--raw SECTION` turns that off for one section, after a warning.
- Never collected: passwords, keys, your files, browser data, command history, environment variables.
- The report ends with what was included and how much of each kind was removed. Read it before you paste it: a redaction can miss a name that is part of a longer word.

Sections: `system`, `hardware`, `storage`, `graphics`, `packages`, `services`, `logs`, `boot`, `network`, `desktop` (the DKDE session logs), `selinux`. The kernel messages and the audit log need root. `man dkreport` has every option.

Put the report in the issue (the templates ask for it) and say what you did before the problem. The specification, with what is not done yet, is `docs/diagnostic-report.md` in the dkbuild tree.
