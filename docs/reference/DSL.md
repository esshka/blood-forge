# Forge/2 character language

Studio supports a **tailored** base outfit for [procedural clothing](TAILORING.md). Use Forge/3 for pattern commands and [XPBD dynamics](DYNAMICS.md).

For expressions, reusable procedures, loops, transforms and the parameter inspector, see [Forge/3](PROCEDURAL.md). The geometry and socket reference below also applies to procedural components.

A recipe selects features on a humanoid rig, defines materials and attaches reusable parts. It is UTF-8 text interpreted by Studio at load time. It cannot run code. A new part needs no change to Blood or the executable.

## Start from a working character

Use a unique **name** for each recipe to keep saves and exports separate. Place imported libraries next to the recipe.

The following standalone recipe works without any library. Save it as Rune.forge.

```text
Forge/2
name=Rune
height=175
skin=B97060
hair=352039
eyes=FFB83A
gaze=sharp
eye_size=97
mouth=smile
haircut=long
bangs=swept
outfit=tunic
armor=mail
boots=high
paint ruby=F32D50

part crest
  gem gold 0 0 0 3 5
  gem ruby 0 0 1.8 2 3
end
equip crest chest at=0,0,1
equip crest hair at=-7,14,10 scale=0.6

part wand
  rod wood 0 -8 0 0 32 0 1.4 0.9
  gem gold 0 35 0 3 7
  gem ruby 0 35 1.4 2 4
end
equip wand right_hand turn=0,0,18
```

```powershell
$schema = .\Studio.exe --schema | ConvertFrom-Json
$schema.forge2
$schema.forge2.slots
$schema.body
$schema.joints
.\Studio.exe --character Rune.forge --check
.\Studio.exe --character Rune.forge --sheet
.\Studio.exe --character Rune.forge
```

Use **F5** to re-read the recipe and its libraries. Invalid source leaves the prior model loaded. A successful reload replaces the body sliders with the recipe values and keeps the current take. Reopen the editor to use a different actor name or recompute the starter grip after swapping hand equipment. **H** hides hair and items mounted to the hair socket. The **head** socket stays visible.

## Fields

Start with **Forge/2** on the first line. Use one declaration per line, spaces or tabs between tokens, and a period for decimal points. A line starting with # after trimming is a comment. Each field may occur once. The first choice in each row is the default. For body limits, naming rules and animation commands see [the workflow guide](../guides/CHARACTERS.md).

| Field | Choices |
| --- | --- |
| gaze | round, sharp, gentle |
| brows | level, bold, soft |
| mouth | calm, smile, frown |
| marks | none, gold, freckles |
| haircut | bob, crop, long, twins, moon, none |
| bangs | split, straight, swept, none |
| outfit | tunic, dress, suit, tailored |
| collar | none, cowl, scarf |
| belt | plain, sash, none |
| armor | none, mail, fine_mail, plate |
| boots | short, high |
| bracers, earrings, diadem | off, on |

**eye_size**, **eye_spacing**, **jaw_width**, **nose_depth** and **mouth_width** take integer percentages from 85 through 115. The default is 100. Haircut none hides the fringe. The sash includes a short tabard in place of the tunic or dress skirt. The suit uses a segmented panel layout with the character's palette.

**ears**, **ponytail**, **cloak**, **arrows** and **bow** use the shared equipment ranges from the top-level schema. Zero is the default. Short ears remain when ears is zero. Ponytail sets the tail length for moon or twins. Twins use 43 when omitted. Bow occupies left_hand. Forge/2 uses the armor field for mail. Omit the legacy numeric mail setting.

## Reuse and materials

Save the following as **Pin.parts** beside the recipe.

```text
Parts/1
part pin
    gem gold 0 0 2 1 2
end
```

```text
Forge/2
name=Badge
use Pin.parts
haircut=crop
armor=plate
equip pin head at=0,12,10
```

A library starts with **Parts/1** and contains only part declarations. Each **use** imports a sibling file in source order. Paths and nested imports are unsupported. Name a part or custom material with an ASCII letter followed by letters, digits, underscores or hyphens, 40 characters maximum. Identifiers are case-sensitive. Declare before use.

Set a shared color with `gold=FBC35B`. Add an extra swatch with `paint ruby=E52060` before any part or import that uses ruby. Colors are six hexadecimal RGB digits. The schema lists all material roles including skin, hair, shadow, cloth, lining, leather, steel, jewel and gold. A **tint** option replaces all materials on one instance. Omit tint for a multicolor item.

## Draw new parts

Write `part identifier`, then one or more shape lines, then `end`. Shapes use local design centimetres at 170 cm nominal body height. Positive X points toward the character's left, positive Y up, positive Z forward. Radii and half-extents are half the total dimensions.

| Shape | Arguments following the shape keyword |
| --- | --- |
| oval | material x y z rx ry rz [rollDegrees] |
| box | material x y z rx ry rz [rollDegrees] |
| gem | material x y z halfWidth halfHeight |
| rod | material x1 y1 z1 x2 y2 z2 radius1 radius2 |
| loft | material followed by 2 to 16 groups of x y z rx rz in ascending Y order |
| band | material bottomPercent topPercent clearanceCm |

Box makes a bevelled solid. Rod tapers between endpoints. Loft joins elliptical sections and closes both ends. Keep shape numbers within ±180. Radii and rod length must be at least 0.1, gem radii at least 0.2 and loft section heights at least 0.05 apart.

Fitted **band** parts use the torso socket. They follow body sliders and spine weights. Zero percent is hip level, 100 is shoulder level. Use a span of at least 0.5 percentage points and a clearance of 0.1 to 12 cm. Layer trims slightly above the main fabric.

```text
part vest
  band lining 22 65 1.1
  band gold 62 65 1.4
end
equip vest torso
```

Keep bands in separate parts from rigid shapes. Only tint applies on the torso socket.

## Attach and animate

```text
equip identifier socket at=x,y,z turn=x,y,z scale=1 tint=material
```

All four options are optional. Do not put spaces inside a vector. The editor applies a uniform scale from 0.25 to 2, rotates about local X, Y and Z in that order, then offsets the instance. Angles are degrees from -360 to 360. Offsets range from -120 to 120 per axis.

| Socket | Origin and binding |
| --- | --- |
| head, hair | Chin level on the head centerline. Follows head size and rotation. |
| chest, back | Front or rear surface at 77% of torso height. Follows the chest. |
| waist | Centerline at 16% of torso height. Follows the pelvis. |
| left_hand, right_hand | Palm grip. The item starts upright and follows the wrist. One item per hand. |
| left_shoulder, right_shoulder | Upper arm pivot. |
| left_wrist, right_wrist | Wrist pivot. Useful for separate cuffs. |
| left_knee, right_knee | Shin pivot. |
| left_foot, right_foot | Ankle pivot. |
| torso | Fitted bands only. |

The loader accepts at most 8 imports, 96 part definitions, 64 shapes per part, 48 instances, 256 instantiated shapes and 64 total materials. The limits apply per character. Rigid parts follow a single bone and bypass skin bulges. The editor does not infer collision clearance, weapon mechanics, facial animation or cloth physics.

For an agent, check the exit status before parsing JSON. On success **--check** returns resolved slots and face measurements, available part names, equipped socket assignments, geometry and pose data. Review the five views from **--sheet** and test motion with **--frame** and **--joint**. Repeat after each change. Keep the recipe and libraries with any saved profile and clip. OBJ is a static export.
