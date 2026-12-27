# Working in Blood Forge

[Back to the project](../../README.md) · [Character files and CLI](CHARACTERS.md)

Start Studio from the project folder. **Body** edits geometry and **Pose** edits motion. Press **Tab** to switch between them.

![Body editor showing the ten parameters of the bundled armor and weapon](../assets/body-editor.png)

## Parameters and saved files

In **Body**, drag a parameter to rebuild the mesh. **D** switches between recipe parameters and body proportions. Press **F5** after editing a recipe or parts file. A successful reload keeps the current clip but resets unsaved body and parameter changes.

| Active panel | Save with **S**, load with **L** |
| --- | --- |
| Body → Parameters | `Name.params` stores the recipe controls |
| Body → Proportions | `Name.profile` stores measurements |
| Pose | `Name.pose` stores the full clip and playhead |

For the sample, **Open Sauron.cmd** creates a working copy of the bundled pose on first use. Subsequent launches through that script load your saved clip. Run `.\Studio.exe` without arguments to start from the bundled version again.

## Animate

1. Click a frame on the numbered ruler to scrub. Drag a diamond below the numbers to retime its entire pose, including IK targets and easing. Key positions are whole frames and cannot cross their neighbors. **Left / Right** step one frame, **[ / ]** jump between keys and **Home / End** jump to the ends.
2. Press **K** or **+ Key** to sample the current pose. Editing a slider, hand preset, pose preset or IK target between keys automatically inserts a key. Angles are stored in whole degrees. Inserting a key subdivides existing easing curves to preserve adjacent motion within rounding.
3. **Copy** takes the active key. **Paste** writes it at the playhead, replacing any key at that frame. Use **Ctrl+C**, **Ctrl+V**, **Delete**, **Ctrl+Z** and **Ctrl+Y**. Undo keeps up to 32 clip snapshots in memory. One key must remain.
4. Turn the wheel over the timeline to zoom around the cursor. Right-drag the ruler to pan. **Fit** restores the full range. The buttons around **End** change the length by one second or one frame with **Shift**. To shorten past an existing key, first move or remove that key. The rate button cycles through 24, 30 and 60 fps without moving keys.
5. **Play** uses **Loop**, **Bounce** or **Once** at 0.5x, 1x or 2x. Loop wraps at End, so use matching first and last poses for a seamless loop. Bounce returns along the same path. **S** saves the entire clip, including the playhead, to the actor's `.pose` file. **L** loads it. Save body proportions separately in **Body**.

The editor uses a dynamic list of keys, one per frame at most. Frame numbers range from 0 to 4,194,303 for reliable floating-point addressing. Available memory and disk space limit large clips.

### Motion curves

Select the starting key of an interval. At the last key the editor shows the previous interval. The bottom-left label identifies the two frames.

- **Full pose** sets timing for the interval, including IK goals. **Channel** overrides timing for the highlighted joint angle only. Click an angle label to select a channel. Click **Reset channel to full pose** to remove its override.
- **Ease**, **Line**, **Hold** and **Cubic** give smooth, linear, stepped and cubic Bézier timing. Drag either colored handle in the middle graph to edit the cubic. Horizontal distance represents normalized time and vertical distance represents progress, both from 0 to 1.
- The right graph displays the selected angle across the visible frame range. Drag its dots vertically to edit values. Joint limits still apply. This graph shows the FK input before IK constraints.

### Onion skin

Press **O** or click **Onion** to toggle the overlay. Blue marks the earlier pose and orange the later one. **Keys** previews the adjacent authored keys. Click it to cycle through offsets of 1, 3, 6 and 12 frames. The opacity button cycles between Light, Medium and Strong. Each ghost uses the same camera, proportions, IK, floor locks and corrective shapes as the character. Ghosts stop at clip boundaries and are excluded from OBJ exports.

### Drag a hand or foot

Select **Pose**. The **IK** button (`I`) toggles handles. White circles mark free wrists and ankles, mint marks keyed targets, and amber with a square centre marks floor locks. Hiding handles leaves the constraints in place.

- Left-drag a handle, palm or boot to move it parallel to the screen. The wheel changes depth during a drag. **Shift + wheel** swivels the elbow or knee around the chain axis.
- Right-click a handle to release its lock or current target. **X** clears all four targets on the current key. **Mirror edits** mirrors a drag across the world centre line.
- **P** toggles both floor locks. Use **7** or **8** for the character's left or right foot. Drag a lock along the floor or rotate it with the wheel. Locks are shared across the clip. **C** toggles joint correctives.
- Press **B** to pick a joint on the skeleton. **V** shows its weights. Select **Hand** for individual finger joints or **Open**, **Relax** and **Fist**. Presets replace the pose on the active frame. The inspector reports the solved bend when an IK target is active.

ForgePose/4 stores facial weights and curve overrides. Clips without facial animation use ForgePose/3. Older clip versions can still be read. IK targets use world metres. Retain the same body proportions when replaying a clip.

## Proportions and shortcuts

Use **Tab** or the top **Body** button. Drag a slider to update the geometry. Right-click its label or track to restore one value. Height is in centimetres and arm angle in degrees. Other values are percentages of the default proportions. Changing leg length moves the pelvis and adjusts the torso to keep the selected height.

| Control | Action |
| --- | --- |
| Left drag / right drag / wheel | Orbit / pan vertically / zoom |
| 1 / 2 / 3 | Front / side / back, with automatic framing |
| 4 / 5 / 6 | Inspect the hand / shoulders / knees. The camera follows proportion changes. |
| F / H | Frame the face / toggle hair and hair accessories |
| Space / W | Toggle auto orbit / wireframe |
| I / X | Toggle IK handles / clear the selected key's targets |
| P / 7 / 8 | Toggle both foot locks / left / right |
| C | Toggle joint correctives |
| Tab / Enter | Switch Body and Pose / play or pause in Pose |
| B / V | Toggle skeleton picking / skin weight colors |
| S / L | Save / load the active pose, parameters or body profile |
| R | Reset the current frame in Pose or restore proportions and camera in Body |
| E | Export the visible character to the actor's .obj and .mtl |
| Esc | Exit without saving |

Files are written to the working directory and overwrite files with the same names. Keep OBJ and MTL together. To save multiple builds, keep separate copies of the profile and pose files. The profile records body parameters only. Camera, hair visibility and wireframe are session settings.
