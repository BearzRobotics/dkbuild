# libnfs

NFS client library. Imported from Chimera Linux cports (main/libnfs; cports is BSD-2-Clause, Copyright (c) Chimera
Linux contributors) by `dkbuild import-cbuild`.

## History (newest first)

- 8.1.0 r1 (2026-12-28): 8.x builds Kerberos (RPCSEC_GSS) support unless --without-libkrb5, and configure stops without
  gssapi/gssapi.h (the first build failed there): krb5-devel is a build dependency, so the feature is built. Not built.
- 8.1.0 (2026-12-25): 5.0.3 -> 8.1.0 (upstream major release; the user: majors before the world). patches/fix-musl.patch
  is gone: libnfs.h now includes <sys/time.h> on every system but Windows, which is all it did. Not built.
