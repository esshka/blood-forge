# Blood Forge

**Build, pose and animate 3D characters from code.** Write Forge DSL or ask Codex or Claude Code to edit a recipe and render it locally.

[Agent quick start](#agent-quick-start) · [Build and run](#quick-start) · [Plugins](#codex-and-claude-code) · [CLI](#agent-workflow) · [Editor guide](docs/guides/EDITOR.md) · [Forge DSL](docs/reference/PROCEDURAL.md) · [License](#license)

## Agent quick start

**Copy this prompt into Codex or Claude Code** on Windows x64 or an Apple Silicon Mac. Start in any writable folder. The agent can clone the repository for you.

```text
Install Blood Forge and its plugin for the client I’m using now.
Use the current Blood Forge folder if present. Otherwise clone
https://github.com/esshka/blood-forge.git into a new folder and work there.
Preserve existing files and edits.

Follow README.md and docs/guides/PLUGINS.md for my OS. If Studio needs
a build, install the missing build tools from official sources and build it.
Run Studio --install-plugin codex or Studio --install-plugin claude for
this client only. Verify the client’s plugin list and run Studio --check.

Validate Sauron at frame 22 with crown=51 and head_turn=15, then show me
the timeline PNG with those edits. If the plugin needs a new session,
use the CLI for this preview and tell me how to activate the plugin.
```

### Manual plugin installation

[Build Studio](#quick-start) or extract the Windows ZIP. With the selected client CLI on your PATH, run one command from the Blood Forge folder. Studio includes the MCP server and installer. Neither requires Node.js or PowerShell on macOS.

| Client | Windows · PowerShell | macOS · Terminal |
| --- | --- | --- |
| Codex | `.\Studio.exe --install-plugin codex` | `./Studio --install-plugin codex` |
| Claude Code | `.\Studio.exe --install-plugin claude` | `./Studio --install-plugin claude` |
| Both | `.\Studio.exe --install-plugin both` | `./Studio --install-plugin both` |

Open a new session and ask for the [first preview](docs/guides/PLUGINS.md#first-preview). You can leave the editor closed.

![Blood Forge showing the Sauron sample at frame 22, with arm controls, five keyframes and a cubic easing curve](docs/assets/pose-editor.png)

## Quick start

Blood Forge is written in [Blood](https://blood-lang.org/). The CLI, agent tools and visual editor all use the same recipe.

**Windows ZIP** — Extract the whole archive to a writable folder. If `Studio.exe` is present, open it and skip the build. Keep the `characters/` directory beside it.

**macOS on Apple Silicon** — Install the Xcode Command Line Tools and [Blood 0.0.24](https://github.com/anomalyco/blood/releases/tag/v0.0.24) for macOS arm64. Run these commands from the project root in Terminal.

```sh
./build.sh
./Studio
```

Studio uses the system Arial fonts. The build links raylib statically. Run `./Studio --check` to validate the bundled character without opening a window. Preview and interactive modes need a desktop session. In the PowerShell examples below, use `./Studio` in place of `.\Studio.exe` on macOS.

Build from the repository root in PowerShell on **Windows x64**. The tested toolchain uses [Blood 0.0.24](https://github.com/anomalyco/blood/releases/tag/v0.0.24), LLVM 22 with Clang and LLD, Visual Studio 2022 Build Tools with C++ and the Windows SDK. The editor uses OpenGL 3.3, Segoe UI and a 1360 × 900 window.

```powershell
.\build.ps1
.\Studio.exe
```

On either platform, the first build downloads [raylib 6.2](https://github.com/raysan5/raylib/releases/tag/6.2), verifies the archive's SHA-256 digest and caches it in `.deps`. The script checks, tests, lints and compiles the project. Close Studio before rebuilding.

1. In **Body**, drag **crown** to reshape the helmet. Right-click the slider to reset it.
2. Press **Tab** and **Enter** to play the three-second guard animation. Pause and drag a keyframe to change the timing.
3. Press **O** to compare neighboring poses or **I** to drag a hand or foot. Press **S** in Pose to save your clip.

To resume the working clip, double-click `Open Sauron.command` in Finder or [Open Sauron.cmd](Open%20Sauron.cmd) on Windows. Running Studio without arguments always opens the bundled version.

## From recipe to render

The sample combines a [character recipe](characters/Sauron.forge), a [library of procedural parts](characters/BaradDur.parts) and a [five-key animation](characters/Sauron.pose). The mace follows the right hand. The cloak and mail apron use rigid attachments, so extreme poses can cross the armor.

| Blood Forge · raylib | Blender · Cycles |
| --- | --- |
| ![Sauron with a flanged mace and dark mantle, rendered directly in Blood Forge](docs/assets/sauron-raylib.png) | ![The same mesh on a pedestal in Blender with worn steel materials and warm rim light](docs/assets/sauron-cycles.png) |

Both views use the same geometry. The Blender render adds materials, lighting and a stage to the frame-zero OBJ. To reproduce the views from a built checkout, run `.\scripts\render-sample.ps1` on a machine with a graphics context. Every run creates a fresh folder under `exports/`.

| Option | Additional output | Requires |
| --- | --- | --- |
| `-Cycles` | Two rendered PNGs and a standalone Blender scene | Blender 5.3 |
| `-Cycles -Draft` | Half-resolution lighting previews | Blender 5.3 |
| `-Video` | A turntable and a three-second animation in MP4 | FFmpeg with libx264 |

Combine `-Cycles -Video` for the complete sample. Use `-Blender` to specify the executable if Blender is installed in a custom location.

## Codex and Claude Code

[Install the plugin](#agent-quick-start) to give your agent access to local recipes. It can inspect parameters with `forge_schema`, validate edits with `forge_check` and show an inline PNG with `forge_preview`. Ask it to export a mesh or open Studio when you want to inspect the result in 3D. See the [full tool list](docs/guides/PLUGINS.md#plugin-tools).

## Agent workflow

An external agent can discover the schema, change a parameter and inspect a pose before writing files. Studio runs locally and requires no model API key.

```powershell
$schema = .\Studio.exe --schema | ConvertFrom-Json
$schema.forge3.geometry

$edit = @('--frame', '22', '--param', 'crown=51', '--joint', 'head_turn=15')
$report = .\Studio.exe @edit --check | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or !$report.valid) { throw 'Character validation failed' }
$report | Select-Object name, frame, bones, vertices, triangles
.\Studio.exe @edit --sheet --export
```

The check is read-only. The last command writes five PNG views and a static OBJ/MTL pair to the working directory. Matching output names are overwritten. Keep the recipe, parts and clip for further editing.

Use `--character path/to/Name.forge` for your own design. This loads its starter motion. Add `--pose` to read `Name.pose` from the working directory. See the [CLI reference](docs/guides/CHARACTERS.md) for snapshots, turntables and frame sequences.

## Documentation

| Task | Guide |
| --- | --- |
| Pose the 52-bone rig, pin feet and edit Bézier curves | [Editor and keyboard shortcuts](docs/guides/EDITOR.md) |
| Define parameters, loops, functions and reusable components | [Forge/3](docs/reference/PROCEDURAL.md) · [Modular parts](docs/reference/DSL.md) |
| Extrude, bevel, sweep, mirror and combine solids | [Geometry](docs/reference/GEOMETRY.md) |
| Fit garments, layer armor and simulate cloth | [Tailoring](docs/reference/TAILORING.md) · [XPBD dynamics](docs/reference/DYNAMICS.md) |
| Generate strands, bangs, braids, tails and curls | [Procedural hair](docs/reference/HAIR.md) |
| Animate blend shapes, gaze, blinks and lip sync | [Faces](docs/reference/FACES.md) · [Dialogue](docs/reference/DIALOGUE.md) |

## Project layout

| Directory | Contents |
| --- | --- |
| `src/` | Blood sources grouped by subsystem. The entry point is `src/app/main.blood`. |
| `tests/` | Blood tests organized by the same subsystems |
| `characters/` | Forge recipes, part libraries and animation clips |
| `src/mcp/` | Native stdio MCP server and plugin installer |
| `integrations/` | Client manifests, authoring skill and transport tests |
| `docs/` | Task guides, language reference and screenshots |
| `scripts/` | Workshop checks, rendering, dialogue tools and packaging |
| `exports/`, `dist/` | Local renders and release archives, both excluded from version control |

## Verification and releases

For optional development checks, run `.\scripts\check-workshop.ps1` on Windows or `pwsh -File ./scripts/check-workshop.ps1` on macOS after building. It checks the example, parameter limits, pose round trips, OBJ output and the standalone recipes in the guides. Add `-Render` for GPU captures or `-VoiceTest` to exercise the Windows speech bridge. Tests use a temporary working directory.

For a source checkout, run `node scripts/check-layout.mjs` to check links, file casing and plugin metadata. See the [release guide](docs/guides/RELEASE.md) for local packaging, CI and the Windows archive.

## License

Blood Forge is licensed under the [Apache License 2.0](LICENSE) (`Apache-2.0`). See [third-party notices](THIRD_PARTY.md) for the measurement data and raylib.

The Sauron example is an unofficial fan interpretation of *The Lord of the Rings*. The software license grants no rights to the underlying character or film designs.
