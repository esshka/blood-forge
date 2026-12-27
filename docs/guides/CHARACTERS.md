# Character recipes and agent workflow

An external agent translates a brief into a UTF-8 character file and optional joint edits. It runs Studio, reads JSON, inspects the rendered images and revises the file. The desktop app has no embedded chat model or cloud dependency. The interactive editor and command line share the character builder, skeleton and pose evaluator.

## Dialogue

Inspect `.forge3.dialogue` in the schema and compare `.facialRig.weights` with `.dialogue.keyedWeights` at an individual frame. Keep the character file, voice WAV and cue library together. See [speech and attention](../reference/DIALOGUE.md) for the animation and MP4 commands.

## Facial performance

Inspect `.forge3.face` in the schema, then check the selected frame's `.facialRig.weights` before capturing it with `--face-view --sheet`. See [Face commands](../reference/FACES.md) for all channels.

## Choose a recipe version

Use [Forge/3](../reference/PROCEDURAL.md) to build procedural components with parameters, expressions and loops. Start with `(.\Studio.exe --schema | ConvertFrom-Json).forge3` for the language features and `.forge2` for shared slots and sockets.

Use [Forge/2](../reference/DSL.md) to author a modular character or share an external part library. Read `(.\Studio.exe --schema | ConvertFrom-Json).forge2` for the new fields. The pose, review and persistence commands below work with all three formats.

## Create a legacy Forge/1 ranger

Run the commands from the project root. In PowerShell on macOS, use `./Studio` in place of `.\Studio.exe`. Forge/1 builds a ranger on the humanoid skeleton.

```powershell
$schema = .\Studio.exe --schema | ConvertFrom-Json
$schema.body
$schema.equipment
$schema.colors
$schema.joints

'Forge/1','name=Scout','height=169','ears=12','mail=1','bow=128','skin=754061','hair=EBDCFF' |
    Set-Content Scout.forge -Encoding utf8
.\Studio.exe --character Scout.forge --check
.\Studio.exe --character Scout.forge --sheet
.\Studio.exe --character Scout.forge
```

Give each character a unique name. Saves replace files with matching names in the working directory. Studio leaves the recipe untouched.

- Start with **Forge/1**. Use one case-sensitive `field=value` per line. Empty lines and lines starting with `#` after trimming are ignored. Unknown fields and duplicates fail validation.
- **name** is required. Start with an ASCII letter and use up to 16 ASCII letters, digits, underscores or hyphens. Studio, Timeline, Onion, CON, PRN, AUX, NUL and names beginning with COM or LPT are reserved regardless of case.
- Body fields use integers. Height is in cm, arm_angle in degrees and the other controls in percent. The schema reports defaults and inclusive bounds. Height targets the nominal body. Hair, gear and the pose affect the bounding box.
- Equipment defaults to zero, which omits that feature. Ears, ponytail, cloak and bow use design centimetres at the 170 cm reference size. Arrows sets the count in the quiver. Mail 1 uses large links and 2 uses a finer weave. Each link has 80 triangles. Omitted colors use the ranger palette. Use six hexadecimal RGB digits without a leading hash.
- Check the exit code. A successful **--check** prints JSON with geometry counts, validity, sampled FK angles in degrees and clip information. It checks parsed values, finite coordinates, weights, face references, normals and material ranges. It cannot detect surface intersections. Invalid arguments and recipe errors return 2. A failed mesh check returns 3. Run this read-only check separately from writes.

## Pose and review

```powershell
$file = 'Scout.forge'
$report = .\Studio.exe --character $file --check | ConvertFrom-Json
$report.angles
.\Studio.exe --character $file --frame 22 --joint head_turn=-22 --joint right_elbow_bend=64 --check
.\Studio.exe --character $file --frame 22 --joint head_turn=-22 --joint right_elbow_bend=64 --timeline --ik --onion
```

A **--joint** batch accepts integer angles within the schema ranges. Left and right refer to the character. The editor validates the batch, samples unedited channels and inserts one key or edits the existing key. An enabled IK target may supersede an FK angle. The ranger idle loops over frames 0 to 90 at 30 fps. Use **--frame** to seek within the current clip.

| Option | Result |
| --- | --- |
| --snapshot | Write Name.profile and Name.pose. Include --pose to extend an existing take. |
| --load --pose | Read saved proportions and animation. Omit either flag to use its recipe default. |
| --export | Write the current pose to Name.obj and Name.mtl. Keep both files together. |
| --preview | Capture Name-editor.png. Add --timeline, --ik or --onion for the animation UI. |
| --frames | Render 30 fps UI playback from frame zero to frame0.png and subsequent numbered files. |
| --sheet | Create 1280 × 1560 hero, front, side, back and portrait PNGs. |
| --turntable | Render a fixed pose from 180 angles. |

Use a separate working directory for experiments. In the UI **S** and **L** save or load just the active tab. To change the recipe defaults, copy any new body values back into the file. Profiles use ForgeProfile/1. Clips use ForgePose/3 for body animation and ForgePose/4 when they contain face data. See [facial animation](../reference/FACES.md).

GPU captures use a hidden raylib window. Choose one capture mode per command. With FFmpeg installed, encode a turntable in PowerShell as follows.

```powershell
.\Studio.exe --turntable
ffmpeg -framerate 30 -i Sauron-turn-%d.png -an -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart Sauron-turntable.mp4
```

Check grip, boot contact and armor clearance from multiple angles. Props follow their sockets, while the fingers remain separately poseable. The OBJ stores a static mesh, base colors and smooth normals. Keep the recipe and clip to edit the rig and animation. Cel shading and outlines are viewer effects.
