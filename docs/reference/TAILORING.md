# Tailoring in Forge/3

Run **Open Sauron.cmd**. The [recipe](../../characters/Sauron.forge) uses the **warplate** garment in [BaradDur.parts](../../characters/BaradDur.parts).

- Drag **skirt_rows** to adjust the number of plate rows. Use **shoulder** and **barbs** for the rigid pauldrons.
- Press **D** for Proportions. Adjust shoulders, chest, waist, hips, leg length or arm size to regrade the same cuts. Use **F5** to reread the source. Save edits first.
- Press **Tab** for Pose and **Enter** to play. Press **G** to export the pattern sheet. Body mode also has a **Patterns** button.

## Make a garment

Save the following as Coat.forge. The sleeve, collar and skirt are independent pieces. The torso has a second layer facing the front. No external library is needed.

```text
Forge/3
name=Coat
param pleats = 12 in 6..20
param length = 54 in 40..82
param rows = 2 in 0..5
paint satin=227D78
lining=232944
gold=E9BB67
outfit=tailored

part base(n,h)
    pattern bodice satin
        profile 12 0.5 48 0.4 99 0.8
        layer 0.28 0.25
        trim gold 90 94
    end
    pattern sleeves satin
        profile 0 0.5 18 1.7 54 0.8 93 3
        lining lining
        folds 8 0.12 0.85 5
        trim gold 93 98
    end
    pattern collar lining
        profile 12 0.4 50 0.8 91 1.6
        arc 180 322
        trim gold 90 100
    end
    pattern skirt lining
        profile 0 0.4 15 1.2 h 12
        folds n 0.1 2.2 4
        hem 3 6
        trim gold 96 99
        ornament gold diamond n 89 1.7
    end
end

part guard(count)
    if count > 0
        pattern bodice steel
            profile 32 0.1 89 0.25
            arc 0 158
            layer 0.65 0.22
            plates gold count 6 6
            lining leather
        end
    else
        pattern bodice lining
            profile 22 0.2 34 0.2
            trim gold 8 15
        end
    end
end

wear base(pleats,length)
wear guard(rows)
```

```powershell
.\Studio.exe --character Coat.forge --check
.\Studio.exe --character Coat.forge --patterns --sheet --export
.\Studio.exe --character Coat.forge --param rows=4 --param pleats=18
```

## Syntax

Define a pattern inside a **part** in a Forge/3 recipe or a **Parts/2** library. Use **wear name(args)** at the top level. Multiple wear calls stack from inside to outside in source order. Within a component, use **emit**, **repeat** and **if** around pattern blocks, and numeric expressions in their fields. Each pattern requires one profile. Place the following details directly in its block, closing it with **end**.

| Directive | Meaning |
| --- | --- |
| `pattern zone material` | Begin a new fitted piece. Use a built-in or previously declared paint. |
| `profile p0 ease0 p1 ease1 ...` | Two to twelve station and ease pairs. Stations ascend by at least 1 in 0..100 and span at least 4 points. Ease adds 0..40 reference cm to each radius. |
| `arc center span` | Center from -360 to 360 degrees and occupied angle from 10 to 360 degrees. Default 0 360. Zero faces forward, 90 faces the character's left. |
| `layer thickness gap` | Shell thickness 0.08..2.5 cm and minimum design gap 0.1..4 cm. Defaults are 0.24 and 0.25. |
| `lining material` | Inner faces. Defaults to the outer material. |
| `folds count startDepth endDepth twist` | 1..24 raised folds, depths 0..6 cm at the first and last profile station, twist in degrees from -90 to 90. |
| `hem lift waves` | Scalloped skirt hem. Lift 0..12 cm and 1..16 waves. Lift cannot exceed 0.3 times the station span. |
| `trim material from to` | Colored band within the cut. Use increasing local percentages in 0..100, at least 0.5 apart. Up to six bands. The first match wins. |
| `ornament material motif count position width` | Diamond, star, leaf or stud in lowercase. Repeat 1..36 times across the arc at a local percentage. Width 0.3..8 cm. Up to four rows. |
| `plates rim rows columns gap` | Divide a cut into 1..8 rows and 1..16 columns. Rim is a material. Gap reserves 1..35 percent of each cell along both axes. |

Profile stations are relative to the body. Trim and ornament positions are relative to the selected cut. For example, a trim from 90 to 100 runs along the last tenth of the cut, even if the profile ends halfway down a limb.

| Zone | Station 0 | Station 100 |
| --- | --- | --- |
| bodice | Hip level | Shoulder line |
| collar | Base of the neck near shoulder height | Chin |
| sleeves | Both shoulder caps | Both wrists |
| left_sleeve / right_sleeve | One shoulder cap | Corresponding wrist |
| skirt | Waistband above the hips | Ankle region |

A 360-degree cut has one welded circumference. Partial arcs receive two side walls. The mesh includes an outer face, an inner lining, hems and any exposed sides. Sleeves share the body generator's arm sections and follow arm angle, shoulder width and the elbow and wrist joints. Folds and shaped hems are incompatible with plates on the same cut. Put them on an inner layer and add the plates with another pattern. A motif whose center lands in a plate gap is omitted. Use a separate component for rigid props or fitted bands. The pattern compiler rejects spatial transforms, mirrored copies, solid booleans and mixed rigid shapes in a garment component.

## Fitting and motion

All linear inputs use the same design centimetres as Forge/3 at 170 cm reference height. The builder interpolates ease between stations, accounts for the thickness and maximum fold relief of earlier cuts that overlap in angle, height and body zone, and tapers the transition away from shorter layers. The fitting envelope is conservative across a covered arc. A new layer can bridge small openings. Use separate arcs for independent front, back and side sections.

If a recipe uses wear without an outfit field, Studio selects **tailored**. This base skips the legacy skirt and plain belt. The automatic layer calculation covers the new pattern system. Manually placed props, legacy outfit parts, decorations, hair and the cape do not add to the fitting envelope. Check their clearances in the sheet views.

The skirt waist follows the trunk. Lower rows respond to the solved thighs and knees. Tapered leg proxies help move the lining clear of the legs, then the exterior follows the same displacement. Raised ornaments follow the actual fabric triangles. Segmented armor is skinned with its underlying region. This is the default drape. Declare a fabric and use `simulate skirt silk` for [inertia, wind and optional self-collision](DYNAMICS.md). Deep squats, intersecting limbs and unusually thick layers can still clip.

## Export and automation

```powershell
$file = 'Coat.forge'
(.\Studio.exe --schema | ConvertFrom-Json).forge3.tailoring
(.\Studio.exe --character $file --check | ConvertFrom-Json).tailoring
.\Studio.exe --character $file --param rows=0 --sheet
.\Studio.exe --character $file --param rows=5 --patterns --export
```

The report counts physical panels, individual armor plates and raised ornaments. The patterns array lists fitted regions, materials, profiles, angles and layer dimensions. Each garment shares the existing procedural work budget. A character may wear up to 24 pattern declarations, before expanding paired sleeves or plate cells.

**--patterns** writes Name-patterns.svg in the working directory. It uses the current proportions and parameter values in the neutral pose, independent of the timeline. Each strip follows measured row perimeters and mean longitudinal spacing. The widest row and developed height are given in millimetres. Dashed lines guide folds, amber lines mark trim and red dots mark motif centers. The reference includes a 100 mm scale. It approximates curved surfaces and does not include ease corrections for real textiles, seam allowances or production sewing instructions.

Save parameters, proportions and poses separately or use **--snapshot**. Load all three with **--preset Name.params --load --pose**. The saved OBJ is a static pose. Keep the source recipe and libraries to edit the outfit. Use different working directories to retain multiple output variants of the same character.
