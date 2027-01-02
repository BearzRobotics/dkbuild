# voice-trainer

Voice Training (AidaPaul/voice-trainer): a voice-training web app in one HTML file. A live pitch graph (autocorrelation)
and a Friture-like spectrogram of the microphone, a 7-stage guided routine (warm-up, counting, blends up and down,
Harvard sentences, resonance on sustained vowels, free practice) with target zones and a reference tone, reference
lines pinned on the graph, and session/exercise recording (MediaRecorder, downloadable). For a singer: sing or speak
against a target pitch and see where the voice sits, follow a daily routine, and record it to listen back.

## Approach

- A static page: no build step and no dependencies (`index.html` carries its script and styles, and loads nothing from
  the network; the install step checks that with grep). Installed to /usr/share/voice-trainer as it is.
- `voice-trainer` (files/, POSIX sh) opens it with `xdg-open` from the file, like phet-simulations; the desktop entry runs
  it. Nothing listens: no local server is started. Served from file:// the page is a secure context in Firefox and
  Chromium, so `getUserMedia` works there: the browser asks for the microphone (on file:// neither browser keeps the
  permission, so it asks each time). Not tried in a browser here.
- `generator.html` (upstream's routine generator for teachers) is installed too (`voice-trainer generator`). It sends
  the teacher's own Claude API key and instructions to api.anthropic.com only when they press Generate. Opened from
  file:// its `fetch('index.html')` is refused by the browser, and the page then asks for index.html to be uploaded
  (upstream's own fallback): choose /usr/share/voice-trainer/index.html.
- Version: v1.0.0 is the newest tag (2026-04-07). main is 13 commits ahead (focus mode, PWA service worker, mobile fixes,
  "Bump to v1.1.0" in CLAUDE.md) but v1.1.0 is not tagged: releases only.
- Icon: upstream's icon.svg came after v1.0.0; the themed `audio-input-microphone` is used.

## Default audio

The input and both output selectors start on "Default" (`getUserMedia({audio: true})`, AudioContext without a sink
id): the browser's default devices, which on FenrirOS are PipeWire's default source and sink. Nothing changed.

## History (newest first)

- 1.0.0 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
