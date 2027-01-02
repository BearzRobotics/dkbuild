# dssi

DSSI ("Disposable Soft Synth Interface"): the plugin API for soft synths that extends LADSPA with MIDI events and
out-of-process GUIs over OSC. Release 1.1.1 (2011) is the last one; the API is finished and still used by
Rosegarden (its "Synth plugin" instruments load DSSI and LV2 synths; its CMake stops without `dssi.h`), Qtractor and
Carla, and by synths such as hexter, WhySynth and Xsynth-DSSI.

What is built: `dssi.h` and `dssi.pc` (in dssi-devel, which depends on ladspa-sdk-devel and alsa-lib-devel because
the header includes both); `jack-dssi-host` (plays DSSI synths from the ALSA sequencer through JACK, so PipeWire's
JACK here); `dssi_list_plugins`, `dssi_analyse_plugin`, `dssi_osc_send`, `dssi_osc_update`; and the example synths in
`/usr/lib/dssi`: trivial_synth, less_trivial_synth, trivial_sampler and karplong (a Karplus-Strong plucked string).
Not built: the two example Qt GUIs, which need Qt 4 (not packaged, end of life).

Changes (in the recipe): `-Werror` removed from the test program's flags, because current alsa-lib's
`<alsa/seq_event.h>` has a `#warning` (checked with clang against the repository's alsa-lib-devel 1.2.16.1 headers:
the only diagnostic). `autoreconf -fi` regenerates the 2011 libtool and config scripts.

Licences: `dssi.h` LGPL-2.1-or-later (COPYING); `jack-dssi-host` a permissive notice of its own ("Permission to use,
copy, modify, distribute, and sell this software for any purpose is hereby granted without fee, provided that the
above copyright notice and this permission notice are included", LicenseRef-jack-dssi-host); the examples and
message_buffer in the public domain; the test program `tests/controller.c` GPL-2.0-or-later (built and run by
`make check`, not installed).

## History (newest first)

- 1.1.1 r1 (2027-01-01, the user: music apps, Rosegarden's dependency): written. Not built.
