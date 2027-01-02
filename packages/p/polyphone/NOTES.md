# polyphone

Polyphone (Davy Triponney): an editor for SoundFont instruments (sf2, sf3) that also opens and exports sfz, dls,
sfArk and GrandOrgue organs, with a built-in synth and MIDI keyboard, a command line that converts soundfonts and
renders MIDI files to WAV, an online soundfont repository (polyphone.io) and an optional local MCP server. Since 2.7.4
the same synth is also a plugin. Built here, with Qt 6: the editor (/usr/bin/polyphone, desktop entry, metainfo, MIME
types and their icons, man pages in 9 languages, embedded translations) and the plugin as LV2
(/usr/lib/lv2/Polyphone.lv2, URI https://www.polyphone.io/plugin), VST3 (/usr/lib/vst3/Polyphone.vst3) and CLAP
(/usr/lib/clap/Polyphone.clap).

## Source

Release 2.8.0 (2027-01-01), the latest; the GitHub tag archive (the release's other assets are AppImages and binary
plugin archives). Its sources/version.txt still reads "2.7.1-BETA": upstream's release workflow writes the tag into it
with packaging/set_version.py first. The recipe writes "2.8.0" the same way, and adds the 2.8 release (2027-01-01) to
the metainfo as that script does (the script is not run: it stamps the build day as the release date).

The plugin is built with JUCE and clap-juce-extensions, which sources/plugin/CMakeLists.txt downloads with
FetchContent unless given local copies: here JUCE's 9.0.4 tag archive and clap-juce-extensions 6bde1083 with its
submodules clap 29ffcc27 and clap-helpers a61bcdf0 (the same two commits as socalabs-voc), passed with
POLYPHONE_JUCE_DIR and POLYPHONE_CLAP_JUCE_EXTENSIONS_DIR. Nothing is downloaded at build time.

## Build choices

- **System RtAudio and RtMidi** (packages/r/rtaudio 6.0.1, rtmidi 6.1.0): upstream's Linux default
  (POLYPHONE_LOCAL_RTAUDIO/RTMIDI off). Debian's package uses the bundled RtAudio instead; not needed here.
- **OpenSSL** (upstream's default; POLYPHONE_WOLFSSL off) for the repository's HTTPS.
- **POLYPHONE_OFFICIAL_BUILD off**: upstream says that option is for its own builds, not distributions (it turns on
  new-version notices).
- **The plugin** (POLYPHONE_BUILD_PLUGIN, off by upstream's default) is on: it is a feature of the release. Upstream
  has no install rule for it; the recipe copies the LV2, VST3 and CLAP bundles from JUCE's artefacts. JUCE also
  builds the standalone "polyphone-player", which upstream does not distribute (plugin/README.md): not installed.
- **Extensions** (POLYPHONE_EXTENSIONS, on): the editor exports its symbols and loads extensions from
  /usr/lib/polyphone/extensions; none are packaged.
- No tests run: tests/synth_core's two programs need soundfonts given on the command line (none in the source), and the
  render tests compare against references rendered beforehand.
- CPU flags: none upstream (no -march/-m*); JUCE uses SSE2 only. JUCE 9.0.4 handles musl itself (execinfo.h with
  `__has_include`, stat64 and the nl_langinfo keys only with __GLIBC__).
- Checked on the host (musl, clang, libc++, `-std=c++17 -march=x86-64 -fsyntax-only`, against the repository's Qt 6,
  sndfile, vorbis, ALSA and PipeWire headers): every synth_core/*.cpp passes; of the editor's core/ sources, the
  ones checked (most of core/, over a hundred files; the run was stopped for time) have no errors. context/,
  sound_engine/, mcp/, the widgets and the plugin sources were not checked.

## Network (for the maintainer)

As upstream, the editor's start page downloads the soundfont list of the online repository
(https://www.polyphone.io/api/soundfonts/list) and the notifications list (…/api/notifications/list) when it opens:
plain GET requests, no account (login only when the user enables "auto_connect"). Left as upstream's design (the
repository browser is a main feature; Debian and Fedora ship it so). `-DPOLYPHONE_NO_SF2_REPOSITORY=ON` would hide the
repository; the notifications request would still be made. The MCP server (an HTTP server on 127.0.0.1) is off until
the user turns it on in the settings or starts `polyphone --mcp`.

## Default audio

The editor plays through RtAudio. With no saved setting it uses the ALSA API (audiodevice.cpp: the default host on
Linux) and the device RtAudio marks as the default output; RtAudio's ALSA back end lists ALSA's "default" PCM first
and marks it default (RtAudio.cpp, probeDevices), and ALSA's default is PipeWire. So it plays to the desktop's default
output with no change. Recording (sample recorder) uses the default input of the same API. JACK and PulseAudio are
other choices in the settings. MIDI inputs are chosen in the settings (RtMidi, ALSA sequencer or JACK). Not tested on
a running system. The plugin's audio is routed by its host.

## Licences

Polyphone GPL-3.0-or-later (sources/LICENSE.txt; sfArkLib in lib/ GPL-3.0-or-later), QtSingleApplication (lib/)
BSD-3-Clause; the plugin adds JUCE 9 (AGPL-3.0-only), clap-juce-extensions, CLAP and clap-helpers (MIT), JUCE's
VST3 SDK (MIT) and LV2 headers (ISC).

## History (newest first)

- 2.8.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02: builddeps gain libxi-devel and rundeps libxi: JUCE 9 includes X11/extensions/XInput2.h and dlopens libXi.so.6 (found writing sg-323 and the ZL plugins). Not built.
- 2027-01-02, the maintainer: keep the startup requests to polyphone.io, as upstream.
