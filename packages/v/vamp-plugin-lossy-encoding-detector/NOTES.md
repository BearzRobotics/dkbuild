# vamp-plugin-lossy-encoding-detector

Vamp Lossy Encoding Detector (Chris Cannam, Queen Mary University of London, 2025): tells whether a recording was
once encoded to a lossy format such as MP3, from the signal alone, so it finds a FLAC or WAV file that was made from an
MP3. Two plugins: the full detector (one verdict for the file, "Original" or "Lossy", and a per-second
classification function) and a quick one that looks at the first 30 seconds. It is a small trained classifier whose
weights are compiled in (weights.cpp, 3.7 MB of numbers); README.md lists the CDs (mostly 1990s) its training clips
came from. The training audio is not distributed, only the weights, under the project's licence.

Release v1.0 (2025-05-28, the only tag; GitHub cannam/vamp-lossy-encoding-detector). Meson build.

Build: meson.build compiles three Vamp SDK sources (FFT.cpp, PluginAdapter.cpp, RealTime.cpp) from a repoint
checkout in vamp-plugin-sdk/ (pinned at vamp-plugin-sdk 44c24877) into the plugin. `setup` replaces them with
`dependencies: dependency('vamp-sdk', static: true)`, the system's SDK found with pkg-config and linked statically
(Vamp plugins carry the SDK; libvamp-sdk.a has the same three files), and removes the checkout's include directory,
which does not exist here (meson stops on a missing include directory). meson.build installs to /usr/local/lib/vamp,
so `install` copies the plugin and its .cat into /usr/lib/vamp by hand. No .n3 file in the release.

Licence: MIT (meson.build's `license: 'MIT'`; every source file's header, the X11 form with a name clause). README
says "new-style BSD"; the headers' text is the MIT/X11 one, and docs/audio-plugins.md's BSD-3-Clause is corrected
here. There is no COPYING: the header of LossyDetector.cpp is installed as the licence file. detect.cpp/detect.h
(generated inference code) have no header and fall under the README's statement.

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3`: the verdict is one labelled value,
which Audacity 3 shows as a label (Analyze menu). Not `tony`.

Test (test.toml): 20 s of stereo pink noise is "Original", the same after an MP3 round trip at 128 kbit/s (ffmpeg's
libmp3lame, which FenrirOS's ffmpeg has) is "Lossy". Run against a plugin built on the workstation with the recipe's
meson commands (clang, libc++, musl, the Vamp SDK from repo/). The package itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
