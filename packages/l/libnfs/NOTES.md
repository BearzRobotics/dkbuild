# libnfs

NFS client library. Imported from Chimera Linux cports (main/libnfs; cports is BSD-2-Clause, Copyright (c) Chimera
Linux contributors) by `dkbuild import-cbuild`.

## History (newest first)

- 8.1.0 r1 (2026-12-28, second try): the link of libnfs.la stopped at "/usr/lib/libidn2.la is not a valid libtool
  archive": the build image's libtool archives (libgnutls.la and others) name it and no package ships .la files (as in
  libiscsi and pkcs11-helper): setup deletes the .la files of the build root. TLS (RPC-with-TLS, GnuTLS and kTLS) is now
  declared: gnutls-devel and linux-headers, and --enable-tls so that configure fails rather than leaving it out. Not built.
- 8.1.0 r1 (2026-12-28): 8.x builds Kerberos (RPCSEC_GSS) support unless --without-libkrb5, and configure stops without
  gssapi/gssapi.h (the first build failed there): krb5-devel is a build dependency, so the feature is built. Not built.
- 8.1.0 (2026-12-25): 5.0.3 -> 8.1.0 (upstream major release; the user: majors before the world). patches/fix-musl.patch
  is gone: libnfs.h now includes <sys/time.h> on every system but Windows, which is all it did. Not built.
