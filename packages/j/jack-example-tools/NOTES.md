# jack-example-tools

The JACK command-line tools and example clients, split out of jack2 in 2022: jack_lsp, jack_connect and
jack_disconnect, jack_transport (with readline), jack_rec (libsndfile), jack_midi_dump, jack_iodelay, jack_property,
jack_bufsize, jack_samplerate, jack_wait, jack_freewheel, alsa_in and alsa_out (an extra ALSA card as JACK ports),
jack_netsource (Opus) and jack_net_master/jack_net_slave (NetJACK), the example clients (jack_simple_client,
jack_metro, jack_midisine, jack_thru_client, ...) and man pages. On FenrirOS they run against PipeWire's libjack
(pipewire-devel ships jack.pc with `jack_implementation=pipewire`, libjackserver and libjacknet).

Source: release 4 (2023-02-02), the latest; the tag archive. Licence: GPL-2.0-or-later (LICENSE).

## Decisions

- Every optional tool built: alsa_in/out, NetJACK, jack_netsource with Opus (opus is built with custom modes, which
  meson checks through opus/opus_custom.h), jack_rec, jack_transport with readline.
- **ZALSA (zita-a2j/zita-j2a internal clients) disabled** (platform reason): they are JACK internal clients loaded
  into the server with jack_load, and PipeWire's libjack does not implement internal clients
  (`jack_internal_client_load` only logs "not implemented"; checked in /usr/lib/libjack.so.0's strings). They would
  also need zita-alsa-pcmi, which is not in the tree yet. zita-ajbridge (the standalone zita-a2j/j2a) is the
  usable form if ever wanted. jack_load, jack_unload and the internal example clients are still installed; they
  only work under jackd.
- No conflict with pipewire: PipeWire installs no jack_* programs (only pw-jack).
- **Inert**: jack_net_slave and jack_netsource listen or send on the network only while the user runs them;
  nothing is started.
- Checked: every tool and example client passes `clang -fsyntax-only -march=x86-64` (and clang++ for the three C++
  files) against PipeWire's JACK headers (jack2-style intclient.h: `-D__JACK2__`, as meson finds). Nothing was
  built.

## Default audio

The tools connect only what the user names. The example clients find ports with
`jack_get_ports(..., JackPortIsPhysical|JackPortIsInput)`, never by system:* names, so under PipeWire their output
goes to the default sink.

jack_thru_client, jack_transport_client, jack_latent_client, jack_tw and the internal client jack_inprocess copy
their input to their output, and upstream connects both the first physical capture ports to their inputs and their
outputs to the physical playback ports: a microphone straight to the speakers. patches/no-capture-autoconnect.patch
removes only the capture connection (outputs only, never input to the speakers); their outputs are still connected,
and a user connects an input in a patchbay. jack_impulse_grabber keeps its capture connection: it plays one impulse
and records the room's answer; it does not pass the input on. jack_simple_session_client does the same as the thru
clients but is not installed (upstream: JACK session is deprecated). The setup step checks every patched file.
Not tested on a running system.

## History (newest first)

- 4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
