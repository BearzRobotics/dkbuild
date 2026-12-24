% DKREPORT(1) Version 0.2.0 | FenrirOS Manual
% Dakota Keeler and contributors
% 2026-12-15

NAME
dkreport - a report of this machine for a bug report, with what identifies you taken out

SYNOPSIS
dkreport [--package NAME]... [--service NAME]... [--lines N] [--since TIME] [--raw SECTION]... [--yes] [--out FILE]

dkreport --advanced [--sections LIST] [--package NAME]... [--service NAME]... [--lines N] [--since TIME] [--raw SECTION]... [--yes] [--out FILE]

dkreport --list

DESCRIPTION
**dkreport** collects what helps someone fix a problem (the FenrirOS version, the kernel, the hardware, versions of the packages you name, the state of services, the last lines of a log, the network layout, SELinux denials) and takes out what identifies you before you see it. Privacy comes before usefulness.

It runs on this machine and prints. It has no network code: it sends nothing, uploads nothing and phones nothing home. It keeps no files, has no identifiers and does not check for updates.

There are two ways to run it. The default is **simple**: the system and the hardware, plus the version of each package you name with **--package** and the log of each service you name with **--service**. **dkreport** shows the whole report and asks once. With **--advanced** every section is offered, and each one is shown and asked about. Naming sections with **--sections** also means **--advanced**.

Nothing goes into the report until you have seen it. The report goes to standard output (or **--out FILE**); the questions and the previews go to the terminal. Read the report before you paste it into an issue: a redaction can miss a name that is part of a longer word or a log message.

REDACTION
Unless a section is named with **--raw**: the host name, the user names of this machine (from /etc/passwd, uid 1000 and up, and the user running it), IPv4 and IPv6 addresses (loopback and 0.0.0.0 stay; a kernel release such as 6.18.58.1-microsoft is not an address), MAC addresses, UUIDs, e-mail addresses, Wi-Fi names, serial numbers and home folders (/home/NAME becomes /home/<user1>). The end of the report says how many of each kind were removed from each section.

Never collected: passwords, keys, the contents of your files and home folder, browser data, Wi-Fi passwords, disk serial numbers, environment variables, command history.

SECTIONS
**system**: the name and version of the OS, the kernel release, the apk version, the package repositories, the init system. **hardware**: the CPU, memory, the machine's vendor and model, disks (no serial numbers), PCI devices. **storage**: block devices with their file system types and mount points, free space. **graphics**: the graphics card and its driver, the DRM devices, the session type, versions of the desktop and graphics packages. **packages**: the version of each package named with **--package**. **services**: the state of the dinit services. **logs**: for each service named with **--service**: its status, its buffered output, the last lines of its log files and the lines naming it in /var/log/messages. **boot**: the last lines of the kernel messages and of /var/log/boot.log. **network**: interfaces, routes and the number of DNS servers. **desktop**: the last lines of the DKDE session logs of the user who runs it (also under **sudo**). **selinux**: the mode, the policy and recent access denials.

Some of it needs root to read: the kernel messages, the audit log, other users' logs. Run **sudo dkreport** for those; a section that could not read something says so.

OPTIONS
--advanced
: Offer every section, with one question for each, instead of the simple report.

--list
: Say what each section collects (the ones in the simple report are marked) and stop. Nothing is collected.

--sections LIST
: Only these sections (comma separated). This means **--advanced**.

--package NAME
: A package whose installed version goes in the packages section. Repeat it.

--service NAME
: A service whose status and log lines go in the logs section. Repeat it.

--lines N
: How many lines of a log or of the boot messages (1 to 5000, default 100).

--since TIME
: Only kernel messages after TIME, as **dmesg --since** reads it (for example "2026-12-15 20:00:00").

--raw SECTION
: Leave that section unredacted. It warns and asks again. Repeat it for more sections.

--yes
: Include every offered section without asking. They are still listed at the end of the report. This is never the default.

--os-release FILE
: Read FILE instead of /etc/os-release for the check below. For tests.

--out FILE
: Write the report to FILE (readable by you only) instead of standard output.

-V, --version
: Print the version.

-h, --help
: Show the options.

SYSTEM CHECK
Before anything is collected, dkreport checks that this is FenrirOS: ID=fenriros in /etc/os-release and the base-files package installed. When it is not, it says what is different and asks whether to make the report anyway (--yes goes on without asking). The report always ends with a "system check" line saying which it was.

EXAMPLES
**dkreport**
: The simple report: the system and the hardware, shown once and asked about once.

**dkreport --package base --package dksysconf**
: The same, with the versions of those packages.

**dkreport --advanced --sections system,packages --package base**
: Only the system and the package versions.

**sudo dkreport --advanced --sections boot,selinux,desktop --out report.txt**
: The boot messages, SELinux denials and the DKDE session logs, written to a file you can read through first.

EXIT STATUS
0 done (also when you chose to include nothing); 1 a wrong value or a file that could not be written; 2 an unknown option.

NOTES
Version 0.2.0 is new and has been tried only on a few machines. It is meant to become **dksysconf report**. Report what it misses, in particular a name or address that got through.

SEE ALSO
**dksysconf**(8), **dksh**(1)

AUTHOR
Dakota Keeler and contributors.
