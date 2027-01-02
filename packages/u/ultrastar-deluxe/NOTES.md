# ultrastar-deluxe

UltraStar Deluxe (USDX), the free SingStar-like karaoke game: sing into a microphone, it shows the pitch you hit
against the song's notes and scores it. Written in Free Pascal (packages/f/fpc), with small C/C++ wrappers.
Named as Debian names it (`ultrastar-deluxe`); the program, data directory and desktop file keep upstream's name
`ultrastardx`. Written for the user's voice/singing apps (2027-01-01).

## Build

- Source: the v2026.12.1 tag archive (the release assets are only AppImages, installers and a Windows zip). It has no
  `configure`: `autogen.sh` (autoreconf) makes it.
- `configure` has to run under bash: configure.ac uses `[[ ]]` and `==`, which dash does not know (`CONFIG_SHELL` so
  that config.status uses bash too).
- `make LDFLAGS=`: the Makefile hands LDFLAGS to FPC with `-k`, which passes them to ld itself, and the build's
  LDFLAGS are clang driver options (`-fuse-ld=`, `-Wl,`) that ld rejects. FPC's own fpc.cfg names GNU ld and the musl
  dynamic linker (packages/f/fpc).
- Features, all on and checked in `src/config-linux.inc` after configure: PortAudio microphone input (upstream's
  default; `--without-portaudio` would use SDL audio input instead), OpenCV webcam (a C++ wrapper library),
  projectM 4 visualisation (packages/p/projectm, written for this; its default is off upstream). Lua 5.4 for the party
  mode plugins. The MIDI emulation backend is upstream's Linux default, so PortMidi is not used.
- FFmpeg: 2026.12.1 has bindings for FFmpeg 4.0 to 9.0 (src/lib/ffmpeg-*). configure maps by library versions: 9.0's
  range is libavutil 61.x (>= 61.1.100), libavcodec 63, libavformat 63, libswscale 10, libswresample 7. FFmpeg 9.1
  (packages/f/ffmpeg) has 61.19.100, 63.24.100, 63.16.100, 10.5.100 and 7.6.100 (read from its headers): the same
  majors, so it builds with the 9.0 bindings.
- No test suite (`!check`).

## Audio devices (patches/default-input-player1.patch)

Output: USDX plays through SDL (switches.inc: SDL playback even when PortAudio is there), which opens SDL's default
device: with sdl2-compat on SDL3, PipeWire's default sink. Nothing to change.

Input: PortAudio (ALSA host API first, UAudioCore_Portaudio). Upstream deliberately assigns no microphone on first
start (URecord.pas UpdateInputDeviceConfig: every channel of a newly seen device is CHANNEL_OFF, "otherwise most
probably the wrong device (internal sound card) will be selected"), so singing does nothing until the user maps a
device channel to a player in Options > Record. USDX reads only the user's config.ini (no system config file), so the
package patches that function: a newly seen device named "default" (ALSA's default PCM, which pipewire-alsa's
/etc/alsa/conf.d/99-pipewire-default.conf sends to PipeWire's default source, the one the desktop's sound settings
pick) gets channel 1 mapped to player 1, unless a channel of another configured device already is. Existing
config.ini files are untouched (only devices not yet in config.ini are new). Not tried on hardware.

## Risks, not yet seen in a build

No FenrirOS package has been built with fpc apart from fpc itself. To watch in the first build: ld.bfd finding the
libraries in /usr/lib; the C++ OpenCV wrapper (a static archive linked by FPC through ld) needs libc++, which it gets
through OpenCV's DT_NEEDED with `--copy-dt-needed-entries` (configure adds it when FPC takes it); FPC's startup files
on musl (crti.o/crtn.o are musl's, there is no GCC crtbegin.o).

## Licences

Code GPL-2.0-or-later (LICENSE, COPYRIGHT.txt). ASSETS.md lists the data: fonts DejaVu (Bitstream Vera), GNU FreeFont
(GPL-3.0-or-later with font exception), Go Noto (OFL-1.1); the background track (CC-BY-SA-3.0); rating icons (GNOME,
CC-BY-SA-3.0 US / LGPL-3.0-or-later). Upstream marks some sounds and the avatars "unknown" (no recorded source) and
the projectM presets as having no licence statement; every distribution ships them. ASSETS.md is installed with the
licences.

## Songs

USDX ships no songs. It looks in /usr/share/ultrastardx/songs and ~/.ultrastardx/songs. The UltraStar song packs
linked by performous.org are packaged (ultrastar-songs-*): the files in /usr/share/ultrastardx/songs/<pack>, with a
link in /usr/share/games/ultrastar/songs for performous.
UltraStar-Deluxe/songs on GitHub (Creative Commons songs, about 290 MB) has no release or tag, only a master branch
last changed 2023-10-03: not packaged (releases only).

## Desktop entry (dists/ultrastardx.desktop)

Name=UltraStar Deluxe, Comment=Karaoke program that evaluates your performance,
Keywords=game;karaoke;singing;song;microphone;sound; AppStream id eu.usdx.UltraStarDeluxe (metainfo installed).

## History (newest first)

- 2026.12.1 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
