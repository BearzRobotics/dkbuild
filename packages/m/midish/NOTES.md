# midish

Midish (Alexandre Ratchov): a MIDI sequencer and filter driven by a small command language, for live playing
(filtering, routing, keyboard splits, controller mapping) and for recording and editing tracks, with undo, import
and export of standard MIDI files. Also `smfplay` and `smfrec` (sh scripts around midish) and the HTML manual.

Source: release 1.5.0 (2026-08-30), the latest; upstream's tarball (the sha256 matches midish.org's .sha256 file).
Licence: ISC. The inventory said "0BSD (unverified)": every source file carries the ISC notice (permission "provided
that the above copyright notice and this permission notice appear in all copies"), which 0BSD lacks. There is no
licence file, so the install writes main.c's notice to /usr/share/licenses/midish/LICENSE.

## Decisions

- Backend: the ALSA sequencer (configure's Linux default). configure builds one backend; sndio (in the tree) is the
  OpenBSD default, raw /dev/midi the fallback. With PipeWire the ALSA sequencer is still the MIDI API.
- The regression suite (`make check`) runs: it drives midish -b over command files and compares saved songs; no
  device is opened.
- Checked: every source file passes `clang -fsyntax-only -march=x86-64 -Wall -DUSE_ALSA` against musl and
  alsa-lib's headers, without warnings. Nothing was built.

## Default audio

midish makes no sound: it sends MIDI to the devices the user attaches (`dnew 0 "FLUID Synth" wo` and the like in
~/.midishrc; the installed example is /usr/share/examples/midish/midishrc, all lines commented). Without one, nothing
is opened. Nothing listens on the network.

## History (newest first)

- 1.5.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
