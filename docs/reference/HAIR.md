# Procedural hair in Forge/3

Save the recipe below as **Iris.forge** and run `.\Studio.exe --character Iris.forge --hair-view --play`. **Enter** pauses or resumes. **U** toggles hair framing, **H** hides the hair and hair-socket accessories, **J** toggles XPBD and **Tab** switches to Pose. **O** in Pose displays neighboring frames. Use **F5** to reload an edited recipe or library.

Drag **drop**, **turns** and **lift** to change the silhouette. Right-click a slider to restore its default.

## A complete recipe

Save this as a UTF-8 .forge file. All coordinates are in local design centimeters relative to the chin. Positive X points toward the character's left, Y points up and Z points forward. The generator applies head size and body height automatically.

```text
Forge/3
name=Iris
param drop = 48 in 32..65
param turns = 3 in 1..6
param lift = 12 in 5..17
hair=582F79
shadow=381953
paint sheen=DA9BE9
fabric fine mass=0.008 follow=3.1 drag=0.038
fabric rope mass=0.016 follow=2.4 bend=0.001 thickness=0.033
simulate hair fine
wind -2 0 -1 gust=0.5 frequency=1

part style(h)
    scalp hair volume=1.04 accent=shadow
    bangs hair count=8 parting=-2 split=1.2 accent=sheen fabric=rigid
    mane shadow count=10 length=28 pin=0.4
    tail hair at=0,19,-10 count=6 length=h lift=lift spread=8 tie=gold
    repeat i in 0..2
        let s=2*i-1
        braid hair at=(s*9),15,1 via=(s*15),12,11 via2=(s*15),-9,17 to=(s*16),(-h*0.5),19 turns=(turns*s) accent=sheen fabric=rope
        curl hair at=(s*8),17,5 length=29 sweep=(s*6) turns=(s*2) radius=1.9
    end
end
groom style(drop)
```

## Components and layers

Use **groom part(args)** at the top level of a Forge/3 recipe. A hair component can use `let`, `set`, `if`, `repeat`, `emit`, scalar functions, expressions and named arguments. Keep clothing, rigid props and hair in separate parts. Place hair using head-local controls. To build symmetric locks, repeat a part for signs −1 and +1 as shown above. Rigid transform, mirror and solid blocks reject hair commands.

One or more groom calls replace the built-in haircut, bangs and ponytail settings. Recipes without groom keep their previous behavior. A scalp is supplied automatically. Use a single explicit scalp layer to customize its paint and volume. Each command starts with a palette name and accepts space-separated `key=value` fields. Enclose expressions with spaces in parentheses. Use commas between vector coordinates.

| Command | Geometry and placement |
| --- | --- |
| `scalp hair volume=1.05 accent=shadow` | Resizes the crown and back cap. The accent paints the back. |
| `strand hair at=8,19,5 via=10,12,8 via2=9,4,10 to=14,-6,13` | One tapered lock on a cubic Bézier guide with optional control points. |
| `bangs hair count=8 parting=-2 split=1 length=11` | An arched fringe distributed across the forehead. Parting shifts the roots and split separates the ends. |
| `mane hair count=15 length=50 spread=7 wave=1.3` | A fan of locks from the crown around the sides and back. |
| `tail hair at=0,19,-10 count=6 lift=12 tie=gold` | A gathered root with separate fanned locks. Use multiple tails for asymmetric styles. |
| `curl hair at=9,17,3 turns=-2.5 radius=2` | A tapered helix around a smooth guide. Reverse the sign of turns to change handedness. |
| `braid hair turns=3 radius=1.65 accent=shadow` | Three phase-shifted locks alternate over and under on a figure-eight path. Accent colors the middle lane. |

## Controls

Run `(.\Studio.exe --schema | ConvertFrom-Json).forge3.hair.commands` for the accepted keys on each command. Unsupported options fail with a source location.

| Field | Range and meaning |
| --- | --- |
| `at`, `via`, `via2`, `to` | Root, first handle, second handle and endpoint as X,Y,Z. Each point must be within 180 cm of the origin. Keep endpoints at least 1 cm apart. |
| `length` | Nominal vertical drop from the root in cm, 3–135 or 3–17 for bangs. Variation and end shaping can change the final drop. |
| `sweep`, `trail`, `lift` | Horizontal X offset, backward Z offset and first handle lift, each −85 to 85 cm. An explicit `to` replaces length, sweep and trail. An explicit `via` replaces lift. |
| `count` | 1–32 locks on a fan. Defaults to 7 for bangs, 13 for mane and 6 for tail. |
| `width`, `volume`, `taper` | Width 0.3–12 cm, depth multiplier 0.4–2.5 and tip width fraction 0.06–1. Scalp volume accepts 0.96–1.4. |
| `spread`, `parting`, `split` | Lateral fan spread 0–40 cm, parting −7 to 7 cm and split 0–10 cm. |
| `wave`, `turns`, `phase`, `radius` | Wave amplitude 0–10 cm, signed revolutions −9 to 9, starting phase −360° to 360° and coil or braid radius 0.25–12 cm. |
| `variation`, `seed` | Fan variation 0–0.6 and integer seed 0–1000000. Defaults are 0.12 and 17. Set variation to 0 for uniform lengths. |
| `accent`, `tie` | Named paints for a highlight or braid lane and an optional fixed root ornament. |
| `fabric`, `pin` | Named XPBD material or `rigid`, and pinned root fraction 0–0.9. The root itself is always fixed. |

A character can use 64 layers, 96 visible locks and 60,000 generated hair vertices within the Forge work budget. Each braid counts as three locks. Crown geometry, section caps and ties are included in the vertex budget. Very tight coils, wide sections or intersecting paths can overlap. Check the side and back views when changing control points.

## Motion and validation

`simulate hair fine` assigns a default [XPBD fabric](DYNAMICS.md) to generated locks. A layer's `fabric=rope` overrides that default and can enable motion on its own. `fabric=rigid` fixes that layer to the skull. Without either assignment, hair follows the head rigidly. The scalp and ties always follow the head. Pin fractions default to 0.75 for bangs, 0.33 for the mane and 0.17 elsewhere.

Each active guide uses 13 particles, including one root and up to 11 additional pinned points. Dense rings follow interpolated displacements and rotate with the bent guide. A braid shares one guide across all three lanes. Coils retain their radius around the moving guide. The collision radius is the fabric's **thickness** in meters. Use a larger radius on wide braids and check head turns against shoulders and sleeves. Contact tests operate on guides. Thin details, broad curls or fast turns can still cross clothing or other locks.

```powershell
$file = 'Iris.forge'
(.\Studio.exe --character $file --check | ConvertFrom-Json).hair
.\Studio.exe --character $file --hair-view --param turns=2 --param lift=13 --snapshot
.\Studio.exe --character $file --param drop=56 --hair-view --sheet
.\Studio.exe --character $file --hair-view --pose --motion
.\Studio.exe --character $file --pose --frame 22 --export
```

Use **--pose** after saving the clip with **--snapshot**. **--hair-view** frames head-bound geometry and hair accessories. With **--sheet** or **--motion** it adds `-hair` to the capture prefix. The motion camera uses the full clip bounds. **--export** writes the full posed character. **--check** reports layers, authored fields, effective fabric names, guide counts, visible locks and generated vertex counts. Use `.physics.enabled` to distinguish configured dynamics from **--no-physics** playback.
