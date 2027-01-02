# vocaliscope

Vocaliscope: a real-time vocal visualizer in the browser (Vite + TypeScript, WebGL2, Web Audio; all analysis in a Web
Worker, no backend). A ring shows the sung note as an angle (the 12 pitch classes, like a clock face) and the octave as
the radius; colour and particles show the vowel (F1/F2 from an envelope-domain LPC), breathiness and roughness (band
aperiodicity), vibrato and scoops. Input: the microphone or an audio file. For a singer: see which vowel and pitch
the voice is producing while singing, and how the timbre changes, live. **The interface is Japanese only** (buttons
and labels: ファイル/マイク, the vowels あいうえお); the display itself is graphical.

## Why wip/

**A git snapshot, not a release**: the repository has no tags or releases. Pinned to the HEAD commit of main, 6911252
(2026-07-07), version `0_git20260707`. It waits here for the maintainer to opt it in (AGENTS.md rule 6).

## Build

As upstream's CI (deploy.yml): `npm ci`, `npm run build` (tsc --noEmit, then vite build into dist/), with the
dependencies of upstream's package-lock.json vendored by `npmdeps` (the tree's convention, cf. packages/i/incus-ui):
Vite 6.4, TypeScript 5.9, Vitest 2.1 and their native binaries (esbuild's linux-x64, Rollup's linux-x64-musl are in the
lockfile). `--ignore-scripts`. The Vitest suite (synthetic-signal DSP tests) runs in check; the one test that needs
private recordings skips itself. Vite's `base: './'` makes the built page relative, so it works from any directory.

## Launcher

The built page loads ES module scripts and a module Worker; browsers do not load those from file:// (Chromium refuses
module scripts with origin "null"), so unlike voice-trainer it cannot be opened as a file. `vocaliscope`
(files/, Python, standard library only) serves /usr/share/vocaliscope with http.server on 127.0.0.1 (loopback only) on a
port the system picks, prints the address and opens it with xdg-open. Inert: nothing listens until the user starts it,
and it stops by itself after 10 minutes without a request (the page keeps running once loaded; a reload after that
needs `vocaliscope` again), or at Ctrl+C. The port changes each start, so the browser's microphone permission is asked
again each time (it is kept per origin). The launcher's logic was tried here against a stub directory (serves,
`text/javascript` for .js, exits when idle); the page itself was not tried in a browser.

## Default audio

The microphone is opened with `getUserMedia({audio: {echoCancellation, noiseSuppression, autoGainControl: false}})`, no
device id: the browser's default input (PipeWire's default source). File playback goes to the AudioContext's
default output. Nothing changed.

## History (newest first)

- 0_git20260707 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written as a snapshot in
  wip/. Not built.
- (2027-01-02, the maintainer: opt in both snapshots): opted in and moved from wip/ to packages/. Not built.
