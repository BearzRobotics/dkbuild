# jconvolver

Fons Adriaensen's real-time convolution engine, built on zita-convolver:

- `jconvolver CONFIG`: a JACK client convolving up to 64 inputs with up to 64 outputs (any matrix of impulse
  responses), with zero processing delay (small partitions first, longer ones later). Convolution reverbs of real
  rooms, speaker and headphone correction, Ambisonic and UHJ matrices, crosstalk cancellation.
- `fconvolver CONFIG IN OUT`: the same configuration applied to sound files, offline.
- `makemulti`: joins mono impulse files into one multichannel file.

The configuration language is in README.CONFIG; examples (with the impulse responses of some of them) are in
/usr/share/jconvolver/config-files. Most of the demo reverbs (`/cd /audio/reverbs`) expect the impulse responses of
upstream's separate jconvolver-reverbs.tar.bz2 (below); `demo-reverbs/street.conf` (a street in Antwerp), the
octave-band filters, hilbert.conf and the Ambisonic ones work with what is installed.

## Source and licence

1.1.0 (2021-07-09), the latest on the author's downloads page. GPL-2.0-or-later (every source header, the
configuration examples' headers; COPYING is the GPL-2 text).

jconvolver-reverbs.tar.bz2 (6.3 MB, impulse responses of halls and churches, unversioned, last changed 2009-04-26)
is not packaged: it states no licence. Its sha256 on 2027-01-01 was
b1d9d9f4ce114f764c7e252fe3869c727d5e2bb02c3592d81917bb1e8290ea88, if the maintainer wants it as data.

## Build

- `-march=native` removed from the Makefile (a sed with its check); `-O2` kept.
- The Makefile links with `$(LDFLAGS)` already and takes DESTDIR and PREFIX. No other Makefile change.
- The example configurations go to /usr/share/jconvolver/config-files, not /usr/share/doc: they are inputs the
  programs read (the test uses street.conf and its impulse responses), and documentation may be left out.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): every source file (patched) passes
  `clang++ -fsyntax-only -march=x86-64` against the repository's JACK (pipewire), libsndfile and fftw headers and
  zita-convolver's and clthreads' sources; fconvolver, built and linked with zita-convolver 4.0.3, runs street.conf
  on a 0.5 s 48 kHz sine and leaves the street's echoes (-20 dB) after the sine has ended.

## Default audio

A JACK client (`JackNoStartServer`: it never starts jackd); under PipeWire it runs on pipewire-libs' libjack.so.0.
Upstream connects only what the configuration names (`/input/name N NAME SOURCE`, `/output/name N NAME DEST`); no
shipped example names one, so out of the box nothing was connected. patches/default-ports.patch connects each output
the configuration gives no destination to the physical playback port of the same number, found with
`jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)` instead of jackd's `system:playback_N` names, as
zita-at1 and geonkick do here. PipeWire's libjack lists the default sink's ports first, so a stereo reverb plays on
the desktop's default output (the user, 2027-01-01: apps use the default audio output); under jackd these are
system:playback_1/2. Outputs beyond the first device's ports (a 4-output surround configuration on stereo
speakers) stay unconnected rather than spill onto the next device. A destination in the configuration still wins.
The inputs are left unconnected, as the maintainer decided for x42's JACK programs (JACK_AUTOCONNECT=2, outputs
only): a microphone connected straight through a reverb to the speakers would howl. The user connects a program or a
microphone to the inputs in qpwgraph or Carla, or names a source in the configuration. The setup step checks that
the patch is in and that no capture lookup (`JackPortIsPhysical | JackPortIsOutput`) is left. Not tested on a
running system.

## History (newest first)

- 1.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-ports.patch (outputs only).
  Not built.
