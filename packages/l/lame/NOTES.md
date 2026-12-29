# lame

After Chimera Linux cports: main/lame (cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors). MP3 encoder:
the `lame` program and libmp3lame. Used by ffmpeg, libsndfile, gst-plugins-good, audacity, libopenmpt, cdrdao, k3b,
libbs2b, speechd and xrdp, among others.

## History (newest first)

- 4.1 r1 (2026-12-28): 3.100 -> 4.1 (upstream's releases 3.101, 4.0 and 4.1, 2026, after eight years; the upstream
  check had flagged 4.1 as possibly not real: it is, from LAME's maintainer). The library keeps its soname
  (libmp3lame.so.0). Its exported symbols only grow, except `lame_init_old`, long deprecated: none of the 14 packages in
  the repository that link libmp3lame imports it (checked with `nm -D` on 2026-12-28). Changes for the recipe:
  - the hand-written assembly is gone upstream (vectorised C chosen at run time instead), and `--enable-nasm` with it:
    nasm is no longer a build tool;
  - decoding goes through libmpg123 now (since 3.101; the bundled mpglib is gone), and configure stops without it
    unless told `--disable-decoder`. libmpg123 cannot be a build dependency: it makes a cycle (lame -> mpg123 ->
    libpulse -> libsndfile -> lame; mpg123 is one package with its sound-output modules). So the decoder is off. What
    that costs: libmp3lame's `hip_decode*` functions and the `lame` program's MP3 input (`lame --decode`, re-encoding
    an MP3). None of the 14 packages that link libmp3lame imports a `hip_` or `lame_decode` symbol (`nm -D`,
    2026-12-28), and `mpg123 -w` or ffmpeg decode MP3 files. 3.100 had its own decoder, so this is something 4.1 loses;
    splitting libmpg123 out of mpg123 would bring it back;
  - 4.x installs `lame.pc`; install checks it is there.
  - 4.1 has CMocka unit tests (`--enable-unit-tests`, off by default); they are on, so `make check` runs them.
  - musl's `iconv_open()` refuses the `//TRANSLIT` suffix (a glibc and GNU libiconv extension) that the frontend puts
    on its three target encodings (`ISO_8859-1`, `UTF-8`, `UTF-16LE`), so `lame --tt`, `--ta` and the other tag options
    left the text out of the ID3 tag; 3.100 had the same calls. 4.1's own test_parse_id3 found it (6 of 7 cases failed
    in the world build). setup takes the suffix off those three calls; without it musl writes `*` for a character the
    target cannot hold. Run in scratch on 2026-12-28 with the repository's cmocka: 48 passed, 5 skipped, 0 failed.
  Security hardening is on by default in 4.1 (fortified calls, RELRO, non-executable stack, PIE tools). Not built.
