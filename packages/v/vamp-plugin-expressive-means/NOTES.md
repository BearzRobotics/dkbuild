# vamp-plugin-expressive-means

Expressive Means (method by Frithjof Vollmer, Stuttgart University of Music; code by Chris Cannam, Particular
Programs): Vamp plugins that describe how a performance is played, note by note: onsets and durations, articulation
(noise, dynamics, articulation index), pitch vibrato (rate, range, type) and portamento (glides: range, duration,
direction). Aimed first at bowed strings, but the pitch side (built on pYIN) works for any monophonic line, singing
included: a vibrato's rate and width, scoops and slides between notes. Each analysis comes in an "advanced" plugin
(every output and parameter) and a "semantic" one (the summary labels).

Release v1.0.0 (2023-07-19, the latest tag). Source: the release's asset ExpressiveMeans-source-1.0.0.tar.gz, which
carries ext/ with the code the git tag fetches with repoint: vamp-plugin-sdk, pyin (v1.2), qm-dsp, bqvec,
bqresample, bqaudiostream, bqthingfactory. meson.build compiles the plugin from those copies (the Vamp SDK's plugin
sources, pyin's sources and qm-dsp's maths/MathUtilities.cpp only) and has no switch for system copies, so they are
used as shipped; the bq* libraries are built only into the unit tests. Boost: headers for the plugin (pyin uses
Boost.Math), the static boost_unit_test_framework for the tests (meson.build asks for `static: true`), hence
boost-static. Tests are `enabled` so they cannot drop silently. No CPU-specific flags in meson.build.

Licence: GPL-2.0-or-later (COPYING, meson.build; pyin and qm-dsp's MathUtilities.cpp are GPL-2.0-or-later too). The
Vamp SDK code compiled in is MIT-style (its COPYING installed beside). The bq* libraries (MIT-style) are in the tests
only. None of qm-dsp's files with unclear terms (maths/pca/pca.c, maths/Polyfit.h; see the report on vamp-plugin-qm)
is compiled.

meson.build installs expressive-means.so and .cat in /usr/lib/vamp; the .n3 is installed by the recipe.

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3` (Audacity 4 hosts no Vamp plugins).
Not `tony`: Tony loads plugins only from its own directory and uses only pYIN.

The dktest test (a note with a 6 Hz vibrato → meanRate 6 Hz; measured 6.02 Hz, range 152 cents) and meson's unit test
were run in a trial build on the workstation (clang, libc++, musl, boost 1.91 from repo/) before writing them. The
package itself is not built.

## History (newest first)

- 1.0.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
