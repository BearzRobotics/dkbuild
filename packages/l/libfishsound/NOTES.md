# libfishsound

libfishsound (Xiph.org): one callback-based C API to decode and encode Vorbis, Speex and FLAC packets, usually fed by
liboggz. Needed by sonic-visualiser (its Ogg reader). All three codecs are built (configure enables each one it finds;
their -devel packages are in builddeps). liboggz and libsndfile are used only by the example programs, which are not
installed.

## History (newest first)

- 1.0.1 r1 (2027-01-01, the user: voice/singing apps; for sonic-visualiser): written. Not built.
