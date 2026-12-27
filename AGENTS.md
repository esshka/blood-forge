# Blood Forge agent guide

Blood Forge is a character editor written in Blood for Windows x64 and macOS arm64. Work from the directory containing `package.blood`. Keep the UI, code comments, recipes, plugin descriptions and project documentation in English.

## First session

- For a character preview, follow [First preview](docs/guides/PLUGINS.md#first-preview). The [README](README.md#agent-quick-start) includes a prompt for a new agent session.
- Prefer the local MCP tools when the user has connected them. Check `forge_catalog` to confirm the checkout. Use `forge_schema` and `forge_check` before rendering. Repeat the requested edits when calling `forge_preview`. Launch `forge_open` only for a requested window.
- A CLI session can work without a plugin. See [character automation](docs/guides/CHARACTERS.md). Keep exports in a new directory under `exports/`. Existing names in the working directory can be overwritten.
- Make character changes in the UTF-8 recipe and sibling parts when possible. Preserve the original design for variants. Keep the recipe name and file stem in sync. The checked-in clip in `characters/` is independent of the artist's working clip.

## Project map

| Location | Responsibility |
| --- | --- |
| `src/app`, `src/ui` | Entry point, CLI, editor state and interaction |
| `src/model`, `src/geometry`, `src/dsl` | Body construction, geometry, [Forge/3](docs/reference/PROCEDURAL.md) parsing and evaluation |
| `src/animation`, `src/face` | Skeleton, IK, timeline, expressions and speech |
| `src/clothing`, `src/hair`, `src/physics` | Tailoring, grooming and XPBD |
| `src/render` | raylib drawing, capture and OBJ export |
| `tests` | Blood tests mirroring the source subsystems |
| `src/mcp` | Native MCP server and plugin installer |
| `integrations` | Client manifests, skill and transport tests |
| `scripts`, `docs` | Build support, packaging, guides, reference and screenshots |

## Editing and verification

- Keep `package.blood` at the root. Blood discovers nested sources in the same `forge` namespace. Add subsystem tests under `tests/<area>/`.
- Run `.\build.ps1` on Windows or `./build.sh` on macOS for Blood checks, tests, lint and compilation. Close Studio before rebuilding the same executable. For an occupied binary, use a separate checkout.
- Run `.\scripts\check-workshop.ps1` (macOS: `pwsh -File ./scripts/check-workshop.ps1`) against the compiled editor. It also exercises the first standalone example in each language reference. Use `-Render` for viewport work and `-VoiceTest` for the optional Windows speech bridge.
- Run `node integrations/test.mjs` for the native MCP server and add `--render` for PNG checks. Use `Studio --install-plugin both --prepare-only` to inspect generated manifests without installing a plugin.
- Keep generated credentials, local plugin paths, personal sessions, caches, binaries and export folders out of Git. The screenshots in `docs/assets/` are curated documentation assets.
- Report the checks you ran and any limits. Preparing a local release does not authorize a push or public upload.
