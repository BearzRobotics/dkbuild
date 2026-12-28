# bind

Imported from Chimera Linux cports: main/bind/template.py (cports is BSD-2-Clause, Copyright (c) Chimera Linux
contributors).

## History (newest first)

- 9.20.32 r1 (2026-12-28): ddns-confgen is a link to tsig-keygen in /usr/sbin, where BIND installs both. The recipe made
  /usr/bin/ddns-confgen -> tsig-keygen, which led nowhere (dktest on the test machine), beside the hard link in /usr/sbin.
  Not built.
- 2026-12-25: 9.20.30 -> 9.20.32 (upstream patch release; 9.21 is the development branch). Not built.
- 2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for
  the administrator: overrides and the boot.d links that enable a service).
