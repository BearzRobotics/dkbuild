# blop

BLOP, Bandlimited LADSPA Oscillator Plugins (Mike Rawes): 29 LADSPA libraries in /usr/lib/ladspa for building
synthesizers in a modular host: bandlimited sawtooth, square, variable-width pulse and triangle oscillators
(wavetables in /usr/lib/ladspa/blop_files/, loaded at run time through LADSPA_PATH or /usr/lib/ladspa), a 4-pole
resonant low-pass filter, ADSR and DAHDSR envelopes, sequencers (16/32/64 steps), quantisers (20/50/100 steps),
sync oscillators, tracker, random, amp, FM, sum/product/difference/ratio, branch, interpolator. doc/blop.rdf
(port hints for lrdf hosts) goes to /usr/share/ladspa/rdf.

drobilla's LV2 port (blop-lv2) is a separate recipe.

## Source

0.2.8 (2004-06-15), the last release, from SourceForge; unmaintained since.

## Build choices

- The tarball's configure (autoconf 2.59, 2004) runs as it is: no autoreconf needed (nothing in it fails on musl
  or clang; config.guess says x86_64-unknown-linux-gnu, which is only a name here). It looks for
  `$ladspa_prefix/include/ladspa.h` with the prefix /usr: ladspa-sdk-devel.
- configure.in throws CFLAGS away and sets its own (-O3 -ffast-math -fPIC ...). `make CFLAGS=...` gives ours
  (-march=x86-64, stack protector) plus upstream's without -O3. The quantisers' rules add -O0 after the flags (the
  author found -O1 and above broke them), as upstream.
- The plugins' link rule `LINK = $(COMPILE) -nostartfiles -shared -lc -o $@` has no LDFLAGS: the recipe gives the
  same rule with `${LDFLAGS}` added (relro/now, our linker). Written with `${}`: the 2004 automake's recursive make
  pastes MAKEFLAGS unquoted into sh (`set fnord $(MAKEFLAGS)`), and the `(` of `$(COMPILE)` was a syntax error
  there (found trying the script). -nostartfiles stays: the plugins define `_init`/`_fini` themselves.
- Translations (de, en_GB plugin names) are not installed: the 2004 gettext macro looks for glibc's internal
  `_nl_msg_cat_cntr`, which musl does not have, and decides "use NLS... no". Fixing it means regenerating the
  build with current gettext; the translated names are those of two locales only. Left as configure decides.
- No source changes.
- Checked on the maintainer's machine (2027-01-01, musl, clang 23; not a dkbuild build): the recipe's scripts
  build and install the 29 plugins and 3 wavetables, linked with `-Wl,--no-undefined` and BIND_NOW; through
  ffmpeg's ladspa filter the sawtooth oscillator at its default 440 Hz gives 444 Hz by zero crossings (a
  bandlimited sawtooth crosses a little more often than its pitch) and 440 Hz by DFT.
  ffmpeg's ladspa filter does not scale the oscillators' and filter's sample-rate-relative controls (hint
  SAMPLE_RATE): it checks them against 0..0.5 and passes the number as Hz, so the test uses the default frequency.

## Licences

GPL-2.0-or-later (COPYING, the source headers).

## AppStream add-on (files/org.fenriros.ladspa.BLOP.metainfo.xml)

Extends the hosts that load LADSPA plugins: `ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` and
`org.audacityteam.Audacity3` (Audacity 3; Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar
(LV2/VST3/CLAP), not EasyEffects (it loads only DeepFilterNet's LADSPA plugin, by name).

## History (newest first)

- 0.2.8 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
