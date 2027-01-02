# pipewire

Imported from Chimera Linux cports: main/pipewire/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
needed by: wireplumber (the session manager), the desktop's audio and screen sharing.
Lean where Chimera enables everything: only ALSA, D-Bus, the PulseAudio server
(pipewire-pulse), the ALSA plugin, V4L2 and the core SPA plugins. No pw-cat
(pw-play, pw-record: needs libsndfile), no Bluetooth,
JACK, GStreamer, libcamera, avahi, echo cancelling, LV2 or ffmpeg: none of them
is in the image or the tree. No logind (the system uses seatd), no rtkit:
realtime limits come from PAM/rlimits. Patches and dinit services are Chimera's
(readiness.patch makes pipewire tell dinit when it is ready).
r2: static libraries too (in pipewire-static), for fully static programs on musl.
2026-11-11: Bluetooth audio (SBC, AAC, aptX, LC3, Opus), AirPlay (RAOP) and Avahi,
pw-cat (sndfile), the PulseAudio tunnel, LV2 filters, X11 bell, its
GStreamer plugin and its JACK library; LDAC and WebRTC echo cancelling
(r7, r8). r9: spatial audio (libmysofa), cameras (libcamera), network audio (ROC).
r10: PipeWire's libjack in /usr/lib (-Dlibjack-path, as Chimera), not /usr/lib/pipewire-0.3/jack: programs linked against JACK (ffmpeg, SDL 3, fluidsynth, mpg123) find it, and it provides so:libjack.so.0.

## History (newest first)

- 1.6.12 r4 (2027-01-01, the user: Performous did not use the default audio device): /etc/alsa/conf.d links to
  50-pipewire.conf and 99-pipewire-default.conf. alsa-lib's alsa.conf loads /etc/alsa/conf.d (and /var/lib, /usr/etc)
  but not /usr/share/alsa/alsa.conf.d, where pipewire installs them, and no package made /etc/alsa/conf.d: ALSA's
  "default" was the first card, not PipeWire. r3 was the world's rebuild. The history above moved here from package.toml.
  Not built.
