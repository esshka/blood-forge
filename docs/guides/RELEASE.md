# Build and package Blood Forge

Start from a Git checkout with a clean index and working tree. Use PowerShell on Windows x64, the [Studio build tools](../../README.md#quick-start), Git and Node.js 20 or newer. The Windows ZIP already contains Studio. You only need a source checkout to produce new archives.

## Local verification

```powershell
.\build.ps1
.\scripts\check-workshop.ps1
node integrations/test.mjs
node scripts/check-layout.mjs
.\scripts\release.ps1 -SkipBuild
```

The build uses Blood on PATH or the default per-user installation. To use the verified CI compiler, run `$bin = .\scripts\ci-blood.ps1` and then `$env:PATH = "$bin;$env:PATH"` in the same shell. The installer downloads the pinned compiler ZIP under `.deps/` and checks its SHA-256 digest. It leaves the system PATH unchanged.

The packaging script builds by default. Use `-SkipBuild` only after building the current revision. It archives the committed Git tree, builds a Windows kit from that snapshot, then unpacks and verifies both archives before copying the results to `dist/`. The version comes from `package.blood`.

| Output | Contents |
| --- | --- |
| `Blood-Forge-<version>-source.zip` | Committed sources and documentation under `blood-forge/`, without Git history |
| `Blood-Forge-<version>-windows-x64.zip` | Studio, a fresh frame-zero OBJ and MTL, the editable sample, plugins, instructions, notices, guides and screenshots |
| `SHA256SUMS.txt` | SHA-256 digests of the two current ZIP files |

The Windows kit includes [the CLI guide](CHARACTERS.md) and [the procedural reference](../reference/PROCEDURAL.md) used by the agent skill. The first launch creates a working pose when you use **Open Sauron.cmd**. The packager leaves the artist's working files alone.

## Optional media

On a graphics workstation, run `.\scripts\render-sample.ps1 -Cycles -Video`. Use the output folder printed by the script as the value of `-MediaDirectory` when running `.\scripts\release.ps1`. The Windows archive will include the two Blender renders, the saved scene and two MP4s under `examples/`. This step requires Blender and FFmpeg. Basic releases work without either.

## Continuous integration

GitHub Actions checks pushes to `main` and `public`, pull requests, version tags and manual runs on Windows. It tests the build, workshop, MCP and release archives without opening a graphics window. Manual runs and tags matching `v*` also retain the ZIPs and checksums as workflow artifacts. The workflow has read-only repository permissions.

For a release, check that the tag matches the version in `package.blood`. Review the source inventory, licenses, sample rights and generated ZIP contents before distributing the artifacts. Publishing a repository or a release is a separate operation.
