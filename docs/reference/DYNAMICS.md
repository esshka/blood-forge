# XPBD cloth and hair in Forge/3

Save the recipe below as **Kite.forge**. Start playback with `.\Studio.exe --character Kite.forge --play`. Use **J** to toggle physics and **O** to inspect adjacent poses. Press **Tab** to return to Body.

Turn **speed** down to zero to isolate inertia. Right-click a slider to restore its default. Use **F5** to reload the recipe.

## A complete small recipe

```text
Forge/3
name=Kite
param speed = 4.5 in 0..10
haircut=twins
ponytail=48
cloak=88
part dress()
    pattern bodice lining
        profile 15 0.4 62 1 99 0.8
    end
    pattern skirt cloth
        profile 0 0.5 25 3 60 14
        folds 12 0.08 2 5
        lining lining
        trim gold 93 98
    end
end
wear dress()
fabric wool mass=0.018 drag=0.045 follow=1.6
fabric silk mass=0.006 stretch=0.00002 bend=0.004 follow=2.5
solver substeps=2 iterations=5 self_collision=1
wind (-speed) 0 (-speed*0.6) gust=0.65 frequency=1
simulate cloak wool
simulate skirt wool
simulate hair silk
ribbon gold right_shoulder silk at=-1,1,-5 length=60 width=3 sweep=-18 trail=12
```

Declare each fabric before referring to it. A **Parts/2** library can define fabrics alongside parts. Put assignments, ribbons, wind and solver settings at the top level of the root **Forge/3** file. Numeric fields accept expressions, including parameter names and functions. Parenthesize expressions that contain spaces. Keep the equals sign in each option next to its key and value.

## Geometry and pins

| Statement | Result |
| --- | --- |
| `simulate cloak wool` | Drives the built-in cloak when its length is nonzero. The neck and shoulder row is pinned to the chest. Both sides of each fold move together. |
| `simulate skirt wool` | Drives every open or closed `pattern skirt` without plates. The waist stays attached. The lining, trim and surface ornaments follow the skirt. Legacy skirts and segmented armor keep their skinned motion. |
| `simulate hair silk` | Assigns a default fabric to [procedural hair](HAIR.md). Each groom layer can override it and define its pinned fraction. On built-in `long`, `twins` and `moon` styles it drives individual swept locks with four pinned rings. Built-in bangs, caps and short cuts stay skinned. |
| `ribbon paint socket silk` | Adds a closed strip to a rig socket, with its entire top edge pinned. Repeat for multiple ribbons. Use chest or waist for the torso. Hiding hair also hides ribbons on the hair socket. |

Each target can have one assignment. The assignment is dormant if that geometry is absent. A recipe may declare up to 16 fabrics and 12 ribbons. A fabric name identifies physical properties. A ribbon's paint selects a palette color independently.

Ribbon options use the same design centimeters as equipment. The default `at=0,0,0` places the top center on the socket. `length=54` sets the downward drop (5 to 180), `width=3.8` sets the top width (0.5 to 24), `sweep=0` shifts the tip along X and `trail=8` curves it toward negative Z. Sweep and trail each allow −80 to 80. Each offset coordinate allows −100 to 100.

## Fabric properties

Write any subset after `fabric name`. Mass applies per simulated point. Distance compliance is measured in m/N. Smaller compliance makes a constraint stiffer.

| Property | Default | Range | Effect |
| --- | ---: | ---: | --- |
| mass | 0.01 | 0.001–1 | Kilograms per free point. More mass reduces acceleration from air drag. |
| stretch | 0.00002 | 0–0.1 | Compliance along the grid and down a lock. |
| shear | 0.00015 | 0–1 | Compliance of the two diagonals in a sheet cell. |
| bend | 0.003 | 0–1 | Compliance of distance constraints across two edges. This approximates bending. |
| follow | 1.7 | 0–30 | Shape spring frequency in Hz. Zero releases the spring while keeping pins. |
| damping | 3 | 0–50 | Internal velocity damping per second. |
| drag | 0.028 | 0–1 | Linear air drag in kg/s. Zero removes the wind response. |
| friction | 0.28 | 0–1 | Tangential motion removed during contact, limited by normal correction. |
| thickness | 0.007 | 0–0.05 | Collision radius in meters. The pattern layer controls visible thickness separately. |

## Environment and solver

`wind x y z gust=0 frequency=0.65` sets the world-space air velocity in m/s. X points toward the character's left, Y points up and Z points forward. Components range from −30 to 30. Gust strength ranges from 0 to 1. Frequency ranges from 0 to 10 Hz. Two spatially varying sine waves modulate the wind deterministically. The default wind is zero.

`solver gravity=9.81 substeps=2 iterations=5 self_collision=0` sets downward acceleration (0 to 40 m/s²), substeps per 60 Hz tick (1 to 4), projection iterations per substep (1 to 12) and optional cloth contacts (0 or 1). Raise substeps for fast motion. Raise iterations for stretched seams.

The solver samples FK, IK and foot contacts at fixed times. Free points integrate gravity and relative air drag. Each XPBD distance constraint uses the multiplier update below, with inverse masses w, substep h, distance error C and compliance c.

```text
alpha = c / (h * h)
deltaLambda = (-C - alpha * lambda) / (wA + wB + alpha)
lambda += deltaLambda
```

Multipliers reset at the start of a substep. Body contacts use 16 moving tapered capsules and a horizontal floor. Optional self-collision uses a spatial hash to find pairs of nonadjacent control points within a piece and between pieces. Body and floor projection runs again after pair separation. The final velocity includes friction and a 12 m/s release limit.

## Playback and output

The timeline drives physics. Pausing freezes the solution. Studio caches control offsets at 60 Hz and samples the nearest tick when scrubbing. Changing the clip, recipe or proportions invalidates the relevant cache. Reverse playback and onion skins use the same forward simulation at the requested time. Loop mode warms the first frame from the last 1.5 seconds of the clip. A matching start and end pose and a whole number of gust cycles help loops join smoothly.

For very long clips Studio reconstructs independent ten-second windows with 1.5 seconds of warm-up. This bounds memory and random seek work. Low damping or a free-hanging fabric with no shape spring may show a discontinuity at a window boundary. Contacts use discrete control points. Very thin, fast or heavily layered surfaces can still intersect, especially between points. Weapons and decorative meshes have no collision shapes.

```powershell
$file = 'Kite.forge'
(.\Studio.exe --schema | ConvertFrom-Json).forge3.physics
(.\Studio.exe --character $file --check | ConvertFrom-Json).physics
.\Studio.exe --character $file --param speed=0 --play
.\Studio.exe --character $file --param speed=9 --frame 45 --sheet
.\Studio.exe --character $file --param speed=6 --frame 45 --export
.\Studio.exe --character $file --frame 45 --no-physics --preview
.\Studio.exe --character $file --motion
```

Pass **--pose** after saving a working clip with **--snapshot**. Without it, the commands use the recipe's starter clip. **--check** lists actual patches, pins, particles, distance constraints and resolved properties. **--motion** renders a fixed-camera sequence at 30 fps named Kite-motion-0.png and up. **--frames** includes the editor UI. **--sheet** renders the selected pose from multiple views. **--export** saves one posed OBJ and MTL. **--patterns** always uses the rest cut. Output goes to the current directory and repeated captures replace matching filenames.

A snapshot saves editable parameters, proportions and clip data. Reopen with the same recipe, **--load --pose --preset Kite.params** to reconstruct dynamics. Keep the recipe and its libraries with the snapshot. The transient particle cache stays in memory.
