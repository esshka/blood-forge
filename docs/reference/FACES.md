# Faces and animation in Forge/3

Save the example as **Rin.forge**. Start `.\Studio.exe --character Rin.forge --face-view --timeline --play`. Press **Enter** to pause, then try **Eyes**, **Brows** and **Mouth**. Each page has eight channels. Select a slider label to inspect its curve. Drag the slider to edit the current frame. Studio inserts a sampled key as needed. Right-click a slider to reset it. **Reset** on a face page clears that key's facial weights and keeps the body pose.

- **F** frames the face. In Pose it also selects the facial controls.
- **Tab** opens Body. Use **jaw** and **slant** to edit the example. **D** switches to body proportions.
- **O** in Pose shows neighboring frames. **J** toggles XPBD on characters with dynamic hair or clothing. Facial animation runs independently.
- Choose **Channel** in the graph to edit timing for one shape. **Full pose** controls the default timing. Use the reset link to inherit the full pose curve again.
- **S** and **L** in Pose save and load the current take. Press **L** to open your saved take.
- **F5** reloads the recipe and its libraries while keeping the current take. **Apply cues** on the Face panel applies the latest expression and blink events to the current timeline. It replaces facial values, retains body keys and inserts new times as needed. **Ctrl+Z** undoes this operation.

For lip sync and eye behavior, use [dialogue layers](DIALOGUE.md). The graph still edits the 24 authored channels. The amber markers show the live result after speech, gaze, automatic blinking and emotion mixing.

## Complete example

```text
Forge/3
name=Rin
param jaw = 0.96 in 0.8..1.2
param slant = 4 in -12..14
eyes=2ABBAA
hair=49305B
paint rose=AA3B59

face skull width=1.02 height=1 jaw=jaw chin=0.94 cheeks=1.03
face eyes width=1.04 height=1.08 tilt=slant spacing=1
face lids upper=1 lower=0.93 lash=1.08 wing=0.9
face iris color=eyes size=1.1 pupil=0.48 shine=1.1 rim=1
face nose width=0.9 depth=0.85 bridge=1.1
face lips color=rose width=1.02 upper=0.86 lower=1.04
face brows color=brow arch=0.38 tilt=-3 thickness=0.96

blendshape smile smile_left=90 smile_right=86 cheek_left=65 cheek_right=59
emotion greeting smile=100 brow_up_left=57 jaw_open=36
expression 0 neutral=100
expression 20 greeting=90 gaze_x=25 curve=line
blink 22 duration=6
expression 45 wink=100
expression 68 surprise=92
expression 90 neutral=100
```

A face region, expression cue or blink enables the procedural head. Recipes that use only the old face fields and haircut choices retain their existing head generator. A shared **Parts/2** library can contain `blendshape` and `emotion` definitions. Declare a mix before referring to it. Put face regions and timed events in the root recipe. Numeric options evaluate Forge expressions and parameters. Wrap expressions containing spaces in parentheses.

## Identity fields

Use `face region key=value ...`. Each option can be assigned once per region. Dimensions are multipliers unless a unit is shown. Colors refer to palette names. The template fits the facial details to the skull, adjusts ear and hair placement, and builds sparse vertex displacements for the 24 shape channels. The upper iris tint is a viewport shading effect.

| Region | Controls and accepted ranges |
| --- | --- |
| skull | width, depth and cheeks 0.88–1.12, height 0.93–1.07, jaw and chin 0.72–1.28 |
| eyes | width and height 0.65–1.35, spacing 0.84–1.16, tilt −22° to 22°, level −0.8 to 0.8 cm |
| lids | upper, lower and lash 0.4–1.8, wing 0–1.8 |
| iris | size 0.65–1.35, pupil 0.18–0.85, shine 0–1.8, rim 0.4–1.8, color |
| nose | width 0.65–1.35, depth and bridge 0.4–1.8, level −0.8 to 0.8 cm |
| lips | width 0.65–1.35, upper and lower 0.4–1.8, level −0.8 to 0.8 cm, color |
| brows | width 0.65–1.35, thickness 0.4–1.8, arch −0.7 to 0.9 cm, tilt −22° to 22°, level −0.8 to 0.8 cm, color |

Unspecified dimensions inherit the base profile, including applicable legacy eye size, spacing, jaw width, nose depth, mouth width, gaze and brow style. Limit tests check finite, closed geometry. Extreme combinations can still make lashes, brows or hair intersect. Inspect profiles and three-quarter views when authoring a new head.

## Expressions and curves

The following stable names identify the built-in deformation channels. Weights are percentages from 0 to 100. Gaze X and Y accept −100 to 100. Positive X points to the character's left. Left and right always refer to the character.

| Page | Channels |
| --- | --- |
| Eyes | blink_left, blink_right, wide_left, wide_right, squint_left, squint_right, gaze_x, gaze_y |
| Brows | brow_up_left, brow_up_right, brow_down_left, brow_down_right, brow_inner, brow_outer, cheek_left, cheek_right |
| Mouth | smile_left, smile_right, frown_left, frown_right, jaw_open, pucker, lip_upper, lip_lower |

Both **blendshape** and **emotion** name a reusable weighted combination of the built-in targets or previous mixes. Their values are added and clamped per channel. The eight built-in presets are **neutral**, **happy**, **sad**, **angry**, **surprise**, **laugh**, **worry** and **wink**. The **Awe** button applies **surprise**. A named mix expands into editable channels when keyed. The underlying vertex targets are generated by Studio. The DSL does not import custom sculpted meshes.

- `expression 30 happy=65 gaze_y=20 curve=ease` sets a complete expression on frame 30. Missing channels start at zero. The outgoing curve can be **ease**, **line** or **hold**. Edit individual cubic handles in the timeline.
- `blink 32 duration=6 side=left` closes the left eye at frame 35 and returns to the sampled expression at frame 38. Side defaults to **both**. Duration defaults to six frames and accepts 2–120. Same-eye blink intervals cannot overlap.
- A recipe accepts up to 64 named mixes and 256 timed facial events. Expression frame numbers must be unique. Studio merges the face track with the starter pose keys, extending the clip if required. Inserting a key rounds sampled joint angles to whole degrees.

## Automation

```powershell
$file = 'Rin.forge'
(.\Studio.exe --schema | ConvertFrom-Json).forge3.face
(.\Studio.exe --character $file --frame 19 --check | ConvertFrom-Json).facialRig
.\Studio.exe --character $file --face-view --timeline --play
.\Studio.exe --character $file --param jaw=1.1 --face-view --sheet
.\Studio.exe --character $file --param slant=-5 --face-view --sheet
.\Studio.exe --character $file --frame 35 --blend greeting=82 --blend gaze_x=-34 --joint head_turn=18 --snapshot --export
.\Studio.exe --character $file --pose --face-view --motion
```

A direct **--blend** channel edit preserves other sampled values. Supplying a named emotion or mix creates a replacement expression, with additional weights added in the same invocation. **--pose** uses the working .pose clip instead of the recipe's starter animation. **--check** reports the authored regions, custom mixes, cue counts and sampled weights. Mix arrays use the order in `.forge3.face.shapes`.

**--face-view** frames the head for previews, sheets and motion. A sheet writes Rin-face.png plus front, side, back and portrait variants. Motion produces Rin-face-motion-0.png and subsequent frames at 30 fps with one camera fitted across the clip. Captures and exports use the current directory and replace matching names.

ForgePose/4 stores face weights and their curve overrides alongside FK angles, world-space targets and foot pins. Studio still reads versions 1–3 and writes version 3 when no facial weights or overrides are present. An OBJ is a single posed mesh. Keep the recipe, libraries, parameters, proportions and .pose file to edit the animation.
