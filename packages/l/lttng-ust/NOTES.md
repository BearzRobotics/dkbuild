# lttng-ust

LTTng userspace tracing library (liblttng-ust). The .NET runtime's CMake build requires its headers on Linux
(lttng/tracepoint.h) for the runtime's event tracing (the libcoreclrtraceptprovider), so it is built rather than switched
off in dotnet.

## History (newest first)

- 2.16.0 r3 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`) name python3 after
  install, followed by a check that none is left. FenrirOS installs python3 only, and dktest on the test machine found
  /usr/bin/lttng-gen-tp with "no python on PATH". Not built.
