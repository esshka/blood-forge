# Procedural dialogue in Forge/3

Save the silent example below as **Echo.forge** and run `.\Studio.exe --character Echo.forge --face-view --timeline --play`. **Enter** replays or pauses. While paused, click a colored interval above the key ruler to sample a speech sound. **Q** compares the result with the keyed expression. **M** mutes the voice independently. The buttons in the strip perform the same actions.

On **Pose > Face**, the cyan controls and graph edit the underlying animation. Amber diamonds and percentages show the mixed result. The active label is shown as phoneme / viseme. Green intervals are vowels, blue intervals are consonants and dark intervals are rests. The amber interval includes anticipation. Use **Tab** to edit the recipe parameters, **F** for a close-up, **J** for hair physics and **O** for onion skins.

## A short silent example

These are animation frames, including fractional frames. The default rate is 30 fps. Cue starts are inclusive and ends are exclusive. This example works without an audio file.

```text
Forge/3
name=Echo
param tempo = 4 in 2..7
face lips width=1.17 upper=0.91 lower=1.1
face iris size=1.12 pupil=0.46

speech intensity=1 blend=1.1 lead=0.4 emotion=0.7
say 4 M:2 AY1:tempo SIL:3 N:2 EY1:5 M:2
phoneme 26 29 IH
phoneme 29 32 Z strength=0.85
viseme 33 38 OO
viseme 38 41 MBP

emotion curious brow_up_left=78 wide_right=20 jaw_open=14
expression 0 neutral=100
expression 45 happy=72
feeling 4 30 curious=50 brow_up_right=25 fade=5
feeling 25 67 happy=65 fade=7
autoblink first=36 interval=52 duration=6 jitter=0.12 seed=14
microsaccades interval=11 amplitude=4 seed=42
look_at 0 -0.4 1.58 1.6 weight=0.9
look_at 29 0.5 1.62 1.4 weight=0.85
look_at 53 left_hand offset=0,0.18,0 weight=0.45
look_at 82 0 1.56 1.5 weight=0.8
```

All dialogue commands opt into the procedural face. Use earlier scalar functions, variables and parameters in numeric fields. Wrap expressions containing spaces in parentheses. Keep intervals in chronological order and avoid overlap on the pronunciation track. Gaps return control to the underlying expression.

## From a line of text to a voiced character

On Windows, **scripts/New-Dialogue.ps1** uses a local System.Speech voice to generate a mono 16 kHz WAV and an editable Parts/2 timeline. The bridge targets English pronunciation. Timing and available phoneme events vary by installed voice.

```powershell
.\scripts\New-Dialogue.ps1 -Name Intro -Text "Hello. Follow my eyes." -Fps 30
```

The files are written to **characters** by default. Pass **-Directory** for another existing folder, **-Voice** to select an installed voice or **-Rate** from −10 to 10 to change speaking rate. **-Force** replaces the two matching output files. Place the following recipe as **Speaker.forge** next to the generated files.

```text
Forge/3
name=Speaker
use Intro.parts
speech intensity=1.05 blend=1.2 lead=0.35 emotion=0.7
autoblink
microsaccades
feeling 0 40 happy=70 fade=8
```

The bridge uses phoneme events first and maps viseme events when a phoneme has no mapping. It carries fractional frame boundaries through to the recipe. The script requires a Windows voice that emits speech timing events.

## Existing recordings

Add `voice Line.wav fps=30` and supply timed phoneme or viseme lines, either directly or in a sibling **Parts/2** file. The voice declaration is optional and can appear once. Use a simple sibling filename. The loader checks the RIFF/WAVE header and duration before rendering. PCM at 8, 16, 24 or 32 bits and 32-bit floating-point audio are supported by the header reader. Mono or stereo 16-bit PCM is recommended for playback.

A recording on its own has no phoneme labels. For an existing voice take, convert timestamps from an aligner into frames with **seconds × source fps**, or enter the boundaries by hand. The text bridge generates a new recording with its own timings. Studio does not perform speech recognition or forced alignment.

- `phoneme 12 15.5 AA1 strength=0.9` maps an uppercase ARPAbet symbol. Vowels also accept stress digits 0, 1 and 2. Digits preserve the label. Use **strength** to control articulation.
- `say 12 M:2 AY1:5 SIL:4` appends contiguous phonemes with individual durations.
- `viseme 24 27 FV` selects a mouth target directly. Use this for other languages or an external viseme track.
- `SIL` and `SP` map to **REST**. Explicit rests close the speaking mouth while keeping facial expression. A gap leaves the keyed mouth intact.
- Up to 4096 pronunciation cues are supported. The starter take extends to the last event or the end of the recording. Loading a saved pose uses that take's own duration.

| Viseme | Phonemes or movement |
| --- | --- |
| REST | SIL, SP |
| MBP | M, B, P with lip closure |
| FV | F, V with upper teeth visible |
| TH | TH, DH with forward tongue |
| TD | T, D |
| KG | K, G, NG |
| CH | CH, JH, SH, ZH |
| SZ | S, Z |
| LN | L, N |
| R | R, ER |
| AA | AA, AH, AE, HH |
| EH | EH |
| EE | IY, IH, Y |
| OH | AO |
| OO | UW, UH, W |

Diphthongs move between targets within a single cue. **AY** goes from AA to EE, **AW** from AA to OO, **OY** from OH to EE, **EY** from EH to EE and **OW** from OH to OO.

## Mixing and attention

| Option | Meaning |
| --- | --- |
| `speech intensity=1` | Overall gain 0–1.5. Individual strength uses the same range. |
| `blend=1.1` | Transition radius in frames, 0–12. The engine limits it to 42% of the shorter sound so brief consonants retain a central pose. Zero makes hard cuts. |
| `lead=0.45` | Anticipation from −12 to 12 frames. Positive values move lips earlier while the recording stays fixed. |
| `emotion=0.65` | Fraction of keyed corner movement retained during speech, 0–1. Lip closure takes priority. |
| `feeling start end happy=55 fade=4` | Add a temporary named mix, preset or facial channel. Up to 128 layers can overlap. Fade is 0–600 frames, capped at half the interval. |
| `autoblink first=30 interval=90 duration=6 jitter=0.18 seed=17 strength=1` | Deterministic bilateral blinks. Interval 6–3600, duration 2–60, jitter 0–0.32, strength 0–1. Duration must fit the shortest randomized interval. A keyed wink suppresses the automatic blink. |
| `microsaccades interval=12 amplitude=4 seed=23` | Small gaze shifts on a 2–240 frame cadence. Amplitude 0–25 is in gaze percentage points. Both seed fields accept integers 0–1000000. |
| `look_at frame x y z weight=1` | A world-space target in meters, up to 100 m per coordinate, with influence 0–1. Maximum 256 increasing target times. |
| `look_at frame right_hand offset=0,0.1,0` | Track a solved hand or foot with a local offset in meters. Valid targets are **left_hand**, **right_hand**, **left_foot** and **right_foot**. |

Studio samples the editable [face channels](FACES.md), fades in the emotion layers, resolves gaze after FK/IK, adds eye motion and blinks, then blends mouth targets. The mouth uses jaw, pucker and lip weights plus four procedural controls for teeth, tongue, spread and seal. The gaze solver moves the eyes within a limited range. Head rotation remains an editable skeletal channel. Targets hold after the last cue. Set weight to 0 to return to keyed gaze.

All layers use absolute time. Scrubbing, onion skins and rendering sample the same result. The recipe stores dialogue. The **.pose** file stores editable body and expression keys. Keep the recipe, libraries, WAV, saved pose and parameters together. **Apply cues** affects keyed expression and blink statements. Live dialogue layers are reevaluated automatically on reload.

## Inspect and export

```powershell
$file = 'characters/Speaker.forge'
(.\Studio.exe --schema | ConvertFrom-Json).forge3.dialogue
$shot = .\Studio.exe --character $file --frame 14 --check | ConvertFrom-Json
$shot.dialogue
$shot.facialRig.weights
.\Studio.exe --character $file --timeline --face-view --play
.\Studio.exe --character $file --frame 14 --no-dialogue --face-view --sheet
.\Studio.exe --character $file --frame 14 --export
.\scripts\Export-Dialogue.ps1 -Character $file -Destination Speaker-preview.mp4
```

**--check** reports the current sound, active viseme, timing, live weights, keyed weights and eight mouth targets in the order jaw, rounding, upper lip, lower lip, teeth, tongue, spread and seal. **--mute** silences playback. **--no-dialogue** bypasses procedural facial layers while leaving the authored animation intact. **--play** starts an unsaved voiced recipe in Once mode. Reverse bounce playback is silent. Playback rate changes also change pitch.

**scripts/Export-Dialogue.ps1** requires FFmpeg on PATH. Use **-FullBody** for a full figure, **-Preset** or **-Pose** for saved edits and **-Force** to replace an existing MP4. The helper renders a 30 fps PNG sequence under **.deps** and combines it with the local WAV. Interactive preview needs an audio output device. Rendering and validation are independent of that device.
