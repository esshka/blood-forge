# Forge/3 procedural modeling

A Forge/3 file is a UTF-8 character recipe with numeric expressions and geometry procedures. The compiler lives in Studio. It expands a recipe into the same shapes, material palette and skeleton used by [Forge/2](DSL.md). Original Forge/1 and Forge/2 files retain their loaders.

See [Tailoring](TAILORING.md) for **pattern** and **wear**, garment grading, segmented armor and SVG pattern export. Use **--schema** and read **forge3.tailoring** for the supported regions, motifs and directives.

See [Geometry operations](GEOMETRY.md) for the extended Forge/3 kernel shipped with Studio 0.10. It adds new shape commands, seeded functions and surface attachments to the same language.

## Procedural dialogue

Use `phoneme`, `say` and `viseme` for pronunciation. Add an optional `voice` WAV and combine `feeling` cues with `look_at`, `autoblink` and `microsaccades`. These layers are sampled over the keyed face. The [dialogue reference](DIALOGUE.md) includes two examples, the unit conventions and the export workflow.

## Faces and expressions

Use `face` to sculpt an identity and `expression` and `blink` to key its performance. Define named mixes with `blendshape` or `emotion` in a recipe or Parts/2 library. The [facial rig guide](FACES.md) covers dimensions, weight ranges, curves, CLI authoring and capture.

## Hair components

Apply a hair part with `groom style(args)`. A part can combine `scalp`, `bangs`, `strand`, `mane`, `tail`, `braid` and `curl` using expressions, loops, functions and separate XPBD fabrics. The [hair guide](HAIR.md) includes a complete recipe, placement controls and capture commands.

## Try the example

Run **Open Sauron.cmd** and try **crown**, **shoulder**, **barbs** and **flanges**. These controls come from [Sauron.forge](../../characters/Sauron.forge). The geometry comes from [BaradDur.parts](../../characters/BaradDur.parts).

- Press **D** to switch between Parameters and Proportions. Right-click a slider to restore its declared default. The arrow buttons on long parameter lists page through ten controls at a time.
- In Parameters, **S** saves Name.params, **L** loads it and **R** resets all public inputs to the recipe defaults. The Proportions and Pose tabs have separate saves. UI edits leave the source untouched.
- Press **F5** to reread the recipe and libraries with the original launch options. Successful reloads replace unsaved parameters and body sliders, pause playback and keep the current clip. Save edits before reloading. If a new input fails validation, Studio reports the error and keeps the previous design.
- Open a fresh session to recalculate the default grip after changing which hands hold objects.

## A complete first program

Save the following as Halo.forge in the Studio directory. This example needs no library.

```text
Forge/3
name=Halo
param spikes = 8 in 4..16
param height_cm = 174 in 150..190
height=height_cm
haircut=bob
hair=302346
jewel=75FFF2
gold=FFD47A

fn angle(i, n) = 360 * i / n

part point(h, w=1.6)
    crystal gold w h
    translate 0 0 (w * 0.42)
        crystal jewel (w * 0.55) (h * 0.65)
    end
end

part crown(radius, count, height=5)
    let half = radius * sin(180 / count)
    let z = radius * cos(180 / count)
    repeat i in 0..count
        rotate y angle(i, count)
            translate 0 0 radius
                if i % 2 == 0
                    emit point(height)
                else
                    emit point(height * 0.7, w=1.2)
                end
            end
        end
        rotate y angle(i + 0.5, count)
            rod gold -half 0 z half 0 z 0.52 0.52
        end
    end
end

equip crown(11.8, spikes, height=6) head at=0,21,-1
```

```powershell
.\Studio.exe --character Halo.forge --check
.\Studio.exe --character Halo.forge --param spikes=12 --sheet
.\Studio.exe --character Halo.forge
```

## Language reference

Write one statement per line. Spaces and tabs separate arguments. Blank lines and full lines starting with # are ignored. Strings, shell commands, arbitrary file access and recursion are outside the language. Use ASCII letters, digits and underscores for numeric identifiers, beginning with a letter. Names are case sensitive. Declare functions and subcomponents before calling them.

| Form | Behavior |
| --- | --- |
| `param n = 8 in 3..16` | Declare a public numeric input. The slider and CLI accept both endpoints. |
| `param phase = 0` | Public input without a slider. Supply a value from the CLI or a preset. |
| `let r = 9 + n/2` | Bind a global or a block-local value. |
| `set r = r + 1` | Change an existing local in the component. Global bindings and component arguments are read-only. |
| `fn rad(d) = d*pi/180` | Define a pure single-expression numeric function. |
| `part leaf(h, w=h/3)` | Begin a reusable component. A default may depend on earlier parameters. |
| `emit leaf(4, w=1)` | Expand a previous component into the current component's local frame. |
| `equip leaf(5) hair at=7,15,8` | Create an independent instance on a rig socket. |
| `repeat i in 0..n` | Iterate integers from zero through n minus one. Equal bounds do zero iterations. |
| `if i%2 == 0` | Select a block. Optional `else` takes the other branch. Zero is false. |
| `translate x y z` | Move the local origin. |
| `rotate y degrees` | Rotate around local x, y or z. |
| `scale factor` | Scale geometry and nested offsets uniformly. |
| `end` | Close a part, loop, conditional or transform. |

Global declarations run in source order. Functions and components capture preceding global values, including overrides. Each invocation has its own parameter bindings. Local variables leave scope at the closing end. Assignments to outer locals survive inner blocks. Changing the visible loop variable does not alter the iteration count. Supply positional component arguments first and named arguments afterward. Numeric function calls use positional arguments only.

### Expressions

Numbers use single-precision floating point. Unary signs bind first, then multiplication, division and modulo, then addition and subtraction, then comparisons. Operators of equal precedence associate left to right. Comparisons `< <= > >= == !=` produce 1 or 0. Modulo is `a - b * floor(a / b)`.

Built-ins include **pi**, **tau**, **abs**, **sqrt**, **sin**, **cos**, **floor**, **ceil**, **round**, **min**, **max**, **clamp(value,low,high)**, **lerp(a,b,t)**, **random(seed,index)** and **noise(seed,x,y)**. Angles use degrees. For example, `sin(90)` gives 1. Keep intermediate magnitudes within 10,000,000. Division by zero, non-finite values, negative square roots and reversed clamp bounds fail with diagnostics.

Use parentheses when a shape coordinate contains spaces, as in `oval gold (x + 2) 0 1 2 3 1`. Numeric body, facial and equipment fields accept whole-valued expressions. Colors, material names, socket names and categorical choices remain literals. Integer slider bounds and an integer default produce whole steps. Other sliders round to hundredths. The compiler enforces integral loop bounds even for CLI values.

### Components and libraries

The [shape and socket reference](DSL.md) covers **oval**, **box**, **gem**, **rod**, **loft** and **band**. The additional shorthand `crystal material w h` centers a gem at the current origin. Design lengths use centimetres at the reference body size. Transform order matters. A translation inside a rotation travels around the rotated axis. A rotation inside a translation spins the object at its offset. An instance's scale, turn and offset apply after its local transforms.

Fit bands through the torso socket. Their dimensions may be expressions, but they cannot be inside rigid transform blocks or mixed with rigid geometry in a component. A component mounted on a hand or another rigid socket moves as a single piece. Use [XPBD physics](DYNAMICS.md) for a cloak, a tailored skirt, long hair or socket ribbons.

Put shared declarations in a sibling file starting with **Parts/2**. It may contain `param`, `let`, `fn`, `fabric`, `blendshape`, `emotion`, `part`, `voice`, `phoneme`, `say` and `viseme` declarations. A recipe can import multiple libraries with `use Name.parts`. Imported names share the recipe namespace. Nested imports are disabled. Existing **Parts/1** items are available for direct equip. Use Parts/2 for subcomponents invoked by emit.

### Automation and presets

```powershell
$schema = .\Studio.exe --schema | ConvertFrom-Json
$schema.forge3
$schema.forge2.sockets
$file = 'characters/Sauron.forge'
$model = .\Studio.exe --character $file --param crown=43 --param flanges=7 --check | ConvertFrom-Json
$model.controls
$model.shapes
.\Studio.exe --character $file --param crown=40 --preview
.\Studio.exe --character $file --param barbs=1.2 --sheet
```

Choose **--preset FILE** or one or more **--param name=number** options. Repeated or undeclared names are errors. Presets use a **ForgeParams/1** header and one numeric assignment per line. Unspecified values come from the recipe.

**--snapshot** writes Name.params, Name.profile and Name.pose for Forge/3. Restore with `--preset Name.params --load --pose`. Use a separate working directory for batch exports to avoid replacing existing output. **--check** is read-only and prints JSON on success. Read the exit status before parsing. A rejected recipe or override returns 2. **--export** writes static OBJ and MTL files. Keep the recipe and libraries for further procedural editing.

### Execution limits

The interpreter uses a shared budget of 200,000 operations per load. Each loop has at most 256 iterations. Expressions allow 192 tokens and 24 levels of nesting. A definition has at most 16 arguments. A program supports 128 global values, 64 numeric functions, 96 procedural component definitions and eight library imports. Each component has at most 512 statements and 16 nested blocks. Numeric calls have a depth limit of 16. Component calls and nested blocks share a depth limit of 24. Local scale must remain within 0.25 to 3 after composition and the local origin within 240 cm. A recipe can mount up to 48 instances and produce up to 256 custom shapes across them. The base character and built-in garments do not count toward this custom shape budget.

Run `.\scripts\check-workshop.ps1 -Render` to verify the recipes, clip exports and GPU capture.
