# Forge/3 geometry kernel

This guide covers [Forge/3](PROCEDURAL.md) and **Parts/2**. The [character and mounting reference](DSL.md) still applies. Dimensions use design centimetres, with +Y up, +Z forward and +X toward the character's left. Angles use degrees. Use one statement per line and parentheses around expressions with spaces.

The [sample library](../../characters/BaradDur.parts) combines lofts, mirrored extrusions, parametric surfaces and swept paths.

## First program

Save this standalone file as Northstar.forge. It cuts a circular opening through a bevelled plate, duplicates a curved rib and places the combined object on the chest.

```text
Forge/3
name=Northstar
param seed = 42 in 0..999
param radius = 2 in 1..3
param quality = 28 in 18..48
part medal(r)
    subtract gold quality
        bevel 0.45 3
            extrude gold 2 -6 -4 0 -7 6 -4 6 4 0 7 -6 4
        end
        sweep steel 24 0 0 -3 r 0 0 3 r
    end
    mirror x
        sweep lining 8 3 -4 1 0.3 5 0 1.3 0.5 3 4 1 0.2
        translate 4 0 1.8
            rotate z (20*random(seed,0))
                crystal jewel 0.6 1.5
            end
        end
    end
end
attach medal(radius) chest at=0,0,8 gap=0.5
```

```powershell
.\Studio.exe --character Northstar.forge --check
.\Studio.exe --character Northstar.forge --sheet --export
.\Studio.exe --character Northstar.forge --param seed=71 --param quality=42
```

## Profiles and paths

| Form | Geometry |
| --- | --- |
| `extrude material depth x0 y0 x1 y1 ...` | A filled XY polygon centered at Z = 0, with caps at ±depth/2 |
| `bevel radius segments` | A block modifying the rims of enclosed extrude and box shapes |
| `sweep material sides x0 y0 z0 r0 x1 y1 z1 r1 ...` | A closed tube with circular cross sections, variable radius and capped ends |
| `mirror axis` | A block retaining the source geometry and adding a reflected copy |

Extrude accepts 3 to 64 vertices in either winding and a depth of at least 0.1. Supply a simple contour without duplicating the starting point. Concave vertices are supported. Avoid collinear triples, repeated points and crossing edges. Use subtraction for holes.

Bevel accepts a radius from 0.05 to 30 and 1 to 8 segments. One segment makes a straight chamfer. Additional segments round the front and back rims. A box also receives corner chamfers in XY. The radius must fit the shortest features and be less than half the extrusion depth. This is a profile operation, so apply it to individual boxes or profiles before other solid operations.

Sweep accepts 3 to 32 sides and 2 to 32 stations. Radius and spacing must be at least 0.05. The path connects stations in order. Parallel transport keeps the orientation of each ring continuous. Use more stations to describe a smooth bend. Exact reversals are invalid. Tight bends can still cause self-intersections.

Mirror accepts **x**, **y** or **z** as the normal of a local mirror plane. A surrounding translate moves the plane. A surrounding rotate turns it. The reflected copy reverses triangle winding. The block runs once, so both sides share the same random samples. The two copies remain separate shells. Place a mirror inside a union if the copies overlap and a single solid is desired.

## Parametric surfaces

```text
surface material nu nv mode xExpression yExpression zExpression [thickness]
```

The expressions receive local **u** and **v** values in the unit interval. The front normal follows the U tangent crossed with the V tangent. Cell counts range from 1 to 64. A wrapped axis needs at least 3 cells. Its final edge connects back to the first vertices, so formulas should be periodic on that axis.

| Mode | Seam |
| --- | --- |
| open | Both axes have boundary edges |
| wrap_u | U is periodic |
| wrap_v | V is periodic |
| torus | Both axes are periodic |

Zero or omitted thickness keeps the sampled sheet. A positive thickness from 0.05 to 20 creates an offset back face and closes exposed rims. Keep the offset smaller than local curvature radii. Collapsed triangles, including repeated vertices at poles, are rejected.

```text
part wave(seed)
    surface cloth 18 10 open (24*u-12) (14*v-7) (sin(360*u)+noise(seed,u*3,v*3)) 0.4
end
part ring(r)
    surface gold 32 10 torus ((r+cos(360*v))*cos(360*u)) ((r+cos(360*v))*sin(360*u)) sin(360*v)
end
```

## Seeded variation

- **random(seed,index)** returns a reproducible scalar in [0,1). Both arguments are integers. Use a loop counter as the index to vary each element.
- **noise(seed,x,y)** returns smooth two-dimensional value noise in [-1,1]. The seed is an integer. Coordinates can be fractional or negative.
- Use a literal seed or a **param** declaration. Samples are independent of execution order. Saving a parameter preset preserves the seed. Changing another parameter, reloading a file or playing a clip never advances a generator.

## Solid booleans

```text
union steel 30
    box steel 0 0 0 5 3 2
    oval jewel 4 0 0 3 3 3
end
```

Each block accepts 2 to 16 closed operands. Each emitted shape is an operand, including shapes inside component calls and mirrors. To group several shapes into one operand, use a nested union. Fitted torso bands and sheets with open edges are invalid operands.

- **union** keeps space inside any operand.
- **intersect** keeps space inside every operand.
- **subtract** removes every subsequent operand from the first one.

The block assigns one material to its result. Resolution is an integer from 10 to 56 cells across the longest dimension of the combined bounds. The grid step must be at least 0.04 cm. Three sets of scanlines classify interior samples. A shared-edge marching tetrahedra pass extracts a welded boundary, followed by constrained smoothing. This is an approximation. Features narrower than a few cells can disappear. Tightly bound cutters reduce unnecessary grid coverage. Raise resolution for fine cuts and keep it low for fast editing. Empty results, open inputs, failed closure and over-budget requests produce diagnostics.

## Surface attachment

```text
attach crest chest at=0,-1,8 gap=0.31 scale=0.82
```

Use **attach** in the recipe wherever a rigid component needs to follow an existing surface. **at** sets a search point relative to the socket. The editor finds the nearest eligible triangle on the generated body, hair or base outfit. It aligns local +Z with the triangle normal, applies the local **turn** and offsets the origin along the normal by **gap** (default 0, range -10 to 10). Scale, tint and component arguments use the same syntax as equip. Account for the thickness of the part behind its local origin.

The anchor stores the triangle and barycentric coordinates. After each FK, IK and corrective pass, the editor reconstructs a tangent frame on the deformed triangle and carries the accessory rigidly. Changing body proportions rebuilds the anchor. Surface selection excludes custom rigid mounts, so changing their order does not change the target. Use **equip** for a fixed socket offset, a held weapon or a fitted torso band. Hair mounts follow hair visibility. Hand occupancy rules also apply to attach.

A nearest-surface probe can land on an unexpected layer close to a seam. Adjust **at** and review the front, side and back views. These commands do not simulate collision, cloth or moving feathers.

## Inspection and regression checks

```powershell
(.\Studio.exe --schema | ConvertFrom-Json).forge3.geometry
.\Studio.exe --character Northstar.forge --param seed=42 --check
.\Studio.exe --character Northstar.forge --param quality=42 --sheet
```

The check report includes **surfaceBindings**, per-item **attached** flags and geometry counts. Custom shapes share the existing per-load expression budget. Generated vertices and boolean grids also consume it. A single boolean contour is limited to 60,000 vertices. Geometry is generated when the recipe is evaluated. Posing and playback reuse the generated triangles. Static OBJ export includes the current pose and attached components.
