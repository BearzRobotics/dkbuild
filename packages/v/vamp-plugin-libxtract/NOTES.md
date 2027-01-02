# vamp-plugin-libxtract

Vamp plugins by Chris Cannam and Jamie Bullock (Queen Mary, University of London) that expose LibXtract's features,
one plugin per feature: 46 in this build (mean, variance, skewness, kurtosis, spectral centroid, spread, rolloff,
flatness, tonality, crest, noisiness, irregularity, tristimulus, smoothness, zero crossing rate, loudness, sharpness,
RMS amplitude, inharmonicity, odd/even ratio, f0, failsafe f0, wavelet f0, MFCC, Bark coefficients, spectrum, peak
and harmonic spectrum, autocorrelation, AMDF, ASDF, DCT, ...). STATUS (installed in the doc directory) says which
ones upstream found odd. Good for timbre, brightness and voice-quality curves next to a spectrogram.

## Source: a snapshot

A git snapshot, not a release: opted in by the maintainer (2027-01-01, all snapshot-only plugins of
docs/audio-plugins.md). The inventory listed this as "the 2012 tag may not build against LibXtract 1.6":

- The only release, tag 0.6.6.20121204, pins LibXtract 0f469381 (2012) and uses LibXtract's float API.
- The default branch changed to the double API in 2013 ("Update to current libxtract (float -> double, etc)") and
  got build fixes and a new exclusion in 2014 and 2024. Its head, 8b5af325 (2024-07-31, "Exclusion and version"), is
  what the Vamp Plugin Pack 2.0 builds. Version `0.6.6.20121204_git20240731`.
- The LibXtract submodule of 8b5af325 is f5423497 (2014-03-27; GitHub's contents API; .hgsubstate still names an
  older 2013 commit, 03eb9cf0, which lacks XTRACT_MIDICENT that libmain.cpp uses: `clang++ -fsyntax-only` fails with
  it and passes with f5423497).

## Why the LibXtract copy and not the tree's libxtract

The Makefile compiles LibXtract's sources into the plugin. libmain.cpp offers one plugin for every value of
LibXtract's feature enum below XTRACT_FEATURES, minus a fixed list of exclusions. LibXtract 1.x (the tree's
libxtract 1.6.0) has about 130 values, several inserted before the ones the plugin knows and many with argument
structures XTractPlugin.cpp does not fill in; linked against it the plugin would offer dozens of untested plugins and
renumber the rest. So the pinned copy is compiled in, as upstream and the Vamp Plugin Pack do.

## Build

Upstream's Makefile, with `PLUGIN_LIBS=/usr/lib/libvamp-sdk.a` (its `-lfftw3f` is a leftover: USE_OOURA is set and
no file uses FFTW). One source edit: LibXtract's constructor printed "LibXtract compiled with ooura FFT" to stdout
whenever a host loaded the plugin, which lands in the results of hosts that write them to stdout (vamp-simple-host,
sonic-annotator); the sed removes the line. `-O3 -ffast-math -fPIC` add no CPU flags.

Checked on the workstation (musl, clang, libc++): the plugin and LibXtract built by hand with the recipe's flags and
the Vamp SDK 2.10 sources, `vamp-simple-host -l` lists 46 plugins, f0 of a 440 Hz sine is 440, the spectral centroid
of a 1 kHz sine about 1010 (test.toml).

## Hosts

AppStream add-on extends `sonic-visualiser`, `org.audacityteam.Audacity3` (the single-value outputs, such as f0,
centroid and loudness, show in Audacity 3's Analyze menu; vector outputs such as MFCC do not, Audacity skips outputs
with more than one bin) and `Partiels`. Not `tony`.

## Licences

Plugins: GPL-2.0-or-later (COPYING, file headers). LibXtract f5423497: MIT (its LICENSE, "Copyright (C) 2012 Jamie
Bullock"; it moved to Zlib later), with dywapitchtrack (MIT, notice installed as dywapitchtrack.txt) and the Ooura FFT
(Ooura's terms, LicenseRef-Ooura-FFT).

## History (newest first)

- 0.6.6.20121204_git20240731 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
