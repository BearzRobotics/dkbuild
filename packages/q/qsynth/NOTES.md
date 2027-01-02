# qsynth

Qsynth (Rui Nuno Capela, rncbc, the author of QjackCtl and qpwgraph): a Qt GUI for FluidSynth, the SoundFont
synthesizer. It runs one or more FluidSynth engines with a MIDI input (here the ALSA sequencer), shows the 16 channels
and their presets, and has knobs for gain, reverb and chorus. It is the General MIDI synth that MIDI programs without
a synth of their own (Rosegarden, MIDI keyboards, `aplaymidi`) play through.

Release 1.0.6 (2026-06-01, "A Mid-Spring'26 Release", the latest; SourceForge qsynth/1.0.6, the same as GitHub tag
v1.0.6). CMake, Qt6 (qtbase with Network for the single-instance support, qtsvg, qttools for the 7 translations),
fluidsynth, libpipewire-0.3. Installs org.rncbc.qsynth.desktop, its metainfo, icons, man pages (en, fr), translations
and two colour palettes in /usr/share/qsynth. No test suite.

## Sound out of the box

Upstream's defaults on Linux (qsynthOptions::loadSetup): MIDI driver `alsa_seq`, MIDI input on, MIDI auto-connect on;
audio driver `jack`; an empty soundfont list. Qsynth does not fall back to FluidSynth's `synth.default-soundfont`
(only the `fluidsynth` command does, in fluidsynth.c), so upstream's Qsynth starts silent until a soundfont is added
in Setup. Two defaults are changed, without touching the source, by a system-wide settings file,
`/etc/xdg/rncbc.org/Qsynth.conf` (files/Qsynth.conf): Qsynth's QSettings("rncbc.org", "Qsynth") reads it after the
user's `~/.config/rncbc.org/Qsynth.conf`, for keys the user's file does not have (Qt's fallbacks; qt6-qtbase is built
with INSTALL_SYSCONFDIR=/etc/xdg). The file applies to the first (default) engine only; engines the user adds have
their own groups.

- `AudioDriver=pipewire`: FluidSynth's native PipeWire driver (fluidsynth is built with it; `fluidsynth -a help` lists
  alsa, file, jack, oss, pipewire, pulseaudio, sdl3). It plays to the default output. Qsynth is built with
  CONFIG_PIPEWIRE, which calls pw_init() for that driver. `jack` (upstream's) would work too through PipeWire's
  libjack; the native driver avoids the JACK layer and Qsynth's JACK port auto-connect.
- `SoundFont1=/usr/share/soundfonts/default.sf2`: FluidR3 GM (soundfont-fluid makes the link, and is a rundep).
  When the user's list is empty, Qt falls back to this key, so removing every soundfont in Setup brings the default
  back at the next start (the same as the `fluidsynth` command, which loads its default when given none). Adding
  any soundfont replaces it. A missing file is skipped by Qsynth (fluid_is_soundfont).

Not changed: the audio buffer (64 frames x 2, upstream's Linux default; FluidSynth's PipeWire driver asks for
node.latency 128/44100, about 3 ms, so PipeWire runs its graph at that quantum while Qsynth plays); the sample rate
44100 (PipeWire resamples).

MIDI: FluidSynth's ALSA sequencer port (client "FLUID Synth (<pid>)", writable, MIDI_GENERIC) is what Rosegarden
connects its "General MIDI Device" to when it loads a file (rosegarden/NOTES.md). With MIDI auto-connect on (upstream's
default, FluidSynth's midi.autoconnect) FluidSynth also subscribes itself to every readable MIDI_GENERIC sequencer port,
now and as ports appear, so a Rosegarden started before Qsynth gets connected as well (Rosegarden adopts a connection
it finds, AlsaDriver::checkForNewClients), and so do MIDI keyboards.

## Desktop entry (org.rncbc.qsynth.desktop)

- Name=Qsynth, GenericName=FluidSynth GUI, Comment=Qsynth is a FluidSynth Qt GUI Interface
- Exec=qsynth -platform xcb %f (upstream's: rncbc's programs run under XWayland on a Wayland session)
- Keywords=Audio;MIDI;ALSA;JACK;FluidSynth;SoundFont;Synthesizer;Sampler;SF2;Qt; then `synth;music;piano;instruments;General MIDI;`
  appended by the recipe for the software centre.
- Categories=Audio;AudioVideo;Midi;X-Alsa;X-Jack;Qt;

## Licence

GPL-2.0-or-later (LICENSE; source headers "either version 2 ... or any later version"; metainfo GPL-2.0+).

## History (newest first)

- 1.0.6 r1 (2027-01-01, the user: Qsynth with a default soundfont, so Rosegarden makes sound): written, with a
  system-wide Qsynth.conf (PipeWire audio, default.sf2). Not built.
