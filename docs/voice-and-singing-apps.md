# Voice and singing apps (2027-01-01)

Apps for learning to sing and training the voice, packaged at the maintainer's request. **None is built yet**: they
build in the next world run. Each recipe's NOTES.md has the details (versions, licences, what was changed and why).

## The apps, by what they are for

| Package | What it does for singing practice |
|---|---|
| **Analyse your voice** | |
| `dream-voicetraining` | Pitch, resonance (formants), vocal weight and quality in real time while you speak or sing, tracked across sessions. Built on Praat. |
| `praat` | The standard voice-analysis tool (speech therapists, voice teachers, phoneticians): pitch, formants, intensity, voice quality, spectrograms; record and measure. |
| `sonic-visualiser` | Record yourself and look at the pitch line of each phrase next to the note you meant (with the pYIN plugin). |
| `tony` | Pitch and note transcription made for singing: sing a melody, see every note and how far off it was. |
| `friture` | A live spectrum, spectrogram and pitch display of the microphone. |
| `lingot` | A tuner: shows how sharp or flat a held note is. |
| **Sing songs** | |
| `performous` | Karaoke game that scores your pitch and timing (also band and dance modes). |
| `ultrastar-deluxe` | Karaoke game that scores your singing (UltraStar format songs). |
| **Train the ear** | |
| `solfege` | GNU Solfege: intervals, chords, scales, rhythm, and singing the intervals it asks for. Development release 3.23.4, opted in (the only one on Python 3). |
| `minuet` | KDE's ear training: intervals, chords, scales, rhythm. |
| `nootka` | Learn notation and pitch; it listens to what you play or sing. |
| **Warm up** | |
| `warmuppy` | Vocal warm-up exercises: plays scales and patterns to sing along with. |

## Recording and writing music

| Package | State | What it does for singing practice |
|---|---|---|
| `audacity` | built (4.0.2) | Record yourself and listen back; cut, loop and slow down a phrase; runs the Vamp pitch plugins above (Analyze menu). |
| `ardour` | built (9.11.0) | Multitrack recording: sing over a backing track, record take after take, comp the best; runs LV2 plugins (tuners, EQ, reverb). |
| `musescore` | recipe 4.7.8, not built yet | Write or open sheet music and play it back: learn a melody by ear, check intervals, make practice tracks at your own tempo and key. Its sounds are the soundfont add-ons below. |

MuseScore's soundfonts are built and show up as add-ons on its page in the Software app: `soundfont-musescore-general`
(its default sounds), `soundfont-fluid`, `soundfont-generaluser-gs`, `soundfont-salamander-grand-piano` and
`soundfont-upright-piano-kw`.

More music apps (recipes written 2027-01-01, not built yet):

| Package | What it is |
|---|---|
| `easyeffects` | Effects on the microphone and the speakers, system-wide through PipeWire: noise reduction, EQ, compressor, de-esser. Makes your practice recordings and calls sound cleaner. |
| `lmms` | Beat making and song writing (1.2.2, the latest stable). Hosts LV2/VST plugins through Carla. |
| `hydrogen` | Drum machine: a beat to sing or practise rhythm with. Add-ons: `hydrogen-drumkits-avl`, `hydrogen-drumkit-forzee-stereo`, `hydrogen-drumkit-circafrique`. |
| `surge-xt` | Synthesizer, standalone or as a plugin, with its factory patches and wavetables. |
| `carla` | Plugin host and patchbay: run any plugin outside a DAW, e.g. a reverb on your microphone. |
| `qpwgraph` | PipeWire patchbay: see and drag every audio connection. |

Plugin suites (add-ons on Ardour's and Audacity's pages): `lsp-plugins`, `x42-plugins` (tuner, meters, EQ,
pitch correction), `zam-plugins`, `dragonfly-reverb`, `calf`. x42's standalone programs connect only their outputs:
connect the microphone to them in qpwgraph. Dexed and Vitalium (synths) are being written.

Zrythm (a DAW) is written but waits in wip/: it needs a Carla release that does not exist yet (2.6).

## Gregorian chant

| Package | What it does |
|---|---|
| `gregorio` | Typesets Gregorian chant in square notation: turns GABC files (the format GregoBase's scores download in, gregobase.net) into scores with LuaLaTeX. A command-line tool, so it is not in the Software app: `apk add gregorio`. |

Download a score from gregobase.net as `.gabc`, then put it in a LaTeX file with `\usepackage{gregoriotex}` and
`\gregorioscore{score.gabc}`, and run `lualatex`. The reference manual is
/usr/share/texmf-dist/doc/luatex/gregoriotex/GregorioRef.pdf. GregoBase's scores are not packaged: the collection
states no licence, and its maintainers were asked (https://github.com/gregorio-project/GregoBase/issues/108).

## Add-on packs

| Package | Contents | Licence |
|---|---|---|
| `vamp-plugin-pyin` | pYIN pitch and note tracker, for Sonic Visualiser and Audacity | GPL-2.0+ |
| `vamp-plugin-aubio` | aubio pitch, onset and note trackers, for Sonic Visualiser and Audacity | GPL-3.0+ |
| `ultrastar-songs-libre` | 1 song (Joshua Morin, "On the run") | CC-BY-SA |
| `ultrastar-songs-usdx` | 6 songs from UltraStar Deluxe's collection (snapshot, opted in) | CC-BY-4.0, CC0, some parts non-commercial |
| `ultrastar-songs-restricted` | 3 songs (Dead Smiling Pirates, Steven Dunston, Pornophonique) | non-commercial |
| `ultrastar-songs-jc` | 24 Jonathan Coulton songs (238 MB) | mostly non-commercial |
| `ultrastar-songs-shearer` | 5 Shearer songs | non-commercial |

Every song pack works in both Performous and UltraStar Deluxe. The non-commercial packs were opted in by the
maintainer; they must be dropped if FenrirOS media or repositories are ever sold.

Left out: the QM Vamp plugins and their qm-dsp library (files with unclear licence terms), MELODIA (closed,
non-commercial), Thor's "Free Software Song" (no licence stated for the recording).

## Microphone and speakers

Every app starts on the system's default input and output, which is what the desktop's sound settings choose:

- The cause of Performous ignoring the sound settings was system-wide: ALSA's "default" device went to the first
  sound card, not to PipeWire. **pipewire r4** fixes it for every ALSA program.
- Performous ships a system config that puts the "default" device first; UltraStar Deluxe gives a microphone named
  "default" to player 1; Praat's recorder starts on the default input; Sonic Visualiser and Tony use PulseAudio
  (PipeWire) instead of JACK's first ports. The others already used the default.
- A choice made in an app's own settings still wins.

## Finding them in the Software app

Search matches an app's name, summary and id today. The catalog now carries each app's desktop **Keywords**
(dkbuild 27452e7f), and the recipes add voice and singing words where upstream had none. The Software app must also
search keywords: dkde issue https://github.com/BearzRobotics/dkde/issues/4. Until then, search by name, or by words
in the summary such as "karaoke", "tuner" or "voice".

## Not checked

Nothing is built. Likely first-build trouble: Tony (2019 code, Qt 5), praat-parselmouth on Python 3.15, UltraStar
Deluxe (the first FreePascal program built here besides the compiler), and missing libc++ includes in older C++.
