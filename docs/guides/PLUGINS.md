# Connect Blood Forge to Codex or Claude Code

**[Copy the agent quick start prompt](../../README.md#agent-quick-start)** to set up your current client and render the first pose in one conversation.

The plugin exposes the local Studio executable over the [Model Context Protocol](https://modelcontextprotocol.io/specification/2025-06-18/basic/transports). Both clients share one [server](../../integrations/server.mjs) and one [authoring skill](../../integrations/plugin/skills/forge/SKILL.md). The server uses standard input and output. It needs no API token, network listener or npm install. Your AI client still controls its own model connection and permissions.

## Install

Use the prebuilt Windows application or [build Studio](../../README.md#quick-start) on Windows or macOS. Install Node.js 20 or newer. Open PowerShell in the project directory. On macOS use PowerShell 7 (`pwsh`). Run the command for the client you want to configure.

| Client | Command |
| --- | --- |
| Codex | `.\connect.ps1 Codex` |
| Claude Code | `.\connect.ps1 Claude` |
| Both | `.\connect.ps1 Both` |

The selected client's CLI must be on PATH. The installer registers the local marketplace `forge-local` and installs `blood-forge@forge-local` in the selected user profile. Open a new session after installation. If the tools are missing, restart the client and check its plugin settings.

To inspect the files before registering anything, run `.\connect.ps1 -PrepareOnly`. The script prints the generated marketplace path under `.deps`. The generated MCP configuration contains absolute paths to Node and the bridge in this checkout. Keep that folder and checkout in place while connected. If you move the project, disconnect the previous marketplace and run setup again.

## First preview

For the [quick start](../../README.md#agent-quick-start), call `forge_catalog` to confirm the connected project. Use `forge_check` with the edits below, omitting `view`. Verify `valid`, `frame`, `params.crown` and `angles.head_turn`. Send the same edits to `forge_preview` with `view` set to `timeline` and show the returned PNG.

If the tools are unavailable in the current session, run this PowerShell block from the project root. It uses the bundled clip and writes the preview into a new folder under `exports/`. It leaves existing renders and working poses untouched.

```powershell
$studio = if ($IsMacOS) { (Resolve-Path ./Studio).Path } else { (Resolve-Path .\Studio.exe).Path }
$recipe = (Resolve-Path .\characters\Sauron.forge).Path
$out = New-Item -ItemType Directory -Path ("exports/preview-" + [guid]::NewGuid().ToString('N'))
Copy-Item .\characters\Sauron.pose -Destination $out.FullName
Push-Location $out.FullName
try {
    $edit = @('--character', $recipe, '--pose', '--frame', '22', '--param', 'crown=51', '--joint', 'head_turn=15')
    $report = & $studio @edit --check | ConvertFrom-Json
    if ($LASTEXITCODE -or !$report.valid -or $report.frame -ne 22 -or
        $report.params.crown -ne 51 -or $report.angles.head_turn -ne 15) { throw 'Unexpected pose' }
    & $studio @edit --timeline --preview
    if ($LASTEXITCODE) { throw 'Preview failed' }
    $report | Select-Object name, frame, @{n='crown';e={$_.params.crown}}, @{n='head_turn';e={$_.angles.head_turn}}
    (Resolve-Path .\Sauron-editor.png).Path
} finally {
    Pop-Location
}
```

## Plugin tools

To save a variant, ask the client to export the same settings and return the file paths. Every tool call starts from the source recipe and the matching clip in `characters/`. Overrides apply to that call only.

| Tool | Result |
| --- | --- |
| `forge_catalog` | The connected project path, build status, recipes and available clips |
| `forge_schema` | Studio's JSON schema or a single section such as `forge3.geometry` |
| `forge_check` | A JSON report with validation results, geometry, controls and pose |
| `forge_preview` | An inline PNG from `editor`, `timeline`, `hero`, `front`, `side`, `back` or `portrait` |
| `forge_export` | Paths to the static mesh, materials and editable snapshot in a new `exports/forge-*` folder |
| `forge_open` | A new visible Studio window and its independent working folder under `exports/` |

The last four tools accept the same edit fields. This is an example of the arguments for `forge_preview`.

```json
{
  "character": "Sauron",
  "frame": 22,
  "params": { "crown": 51 },
  "joints": { "head_turn": 15 },
  "view": "timeline"
}
```

For additional characters, put `Name.forge`, its sibling libraries and an optional `Name.pose` in `characters/`. Use the recipe's **name** as the file stem. The plugin accepts recipe names from the catalog and numeric maps for `params`, `joints` and `blends`. Studio validates the ranges. Previews need a desktop graphics context.

The bridge launches Studio per operation. It cannot read unsaved edits in another window. Save changes in Studio before using them elsewhere. Keep the source recipe and parts alongside exported snapshots when moving a project. Review the recipe's contents before sharing JSON or images with an AI service.

## Verify

Run these checks from a built checkout.

```powershell
node integrations/test.mjs
node integrations/test.mjs --render
```

The first test exercises the MCP handshake, tool discovery, schema queries, validation, isolated export and error handling. The second also verifies timeline and model PNGs. Neither test changes a client profile.

To inspect an installation, use `codex plugin list --marketplace forge-local` or `claude plugin list`. See the official [Codex plugin guide](https://developers.openai.com/plugins/build/plugins) and [Claude Code plugin guide](https://code.claude.com/docs/en/plugins/install) for client-specific management.

## Disconnect

Run the pair for the client you configured. These commands remove the plugin and its local marketplace registration. Your Studio projects and exports remain on disk.

```powershell
# Codex
codex plugin remove blood-forge@forge-local
codex plugin marketplace remove forge-local

# Claude Code
claude plugin uninstall blood-forge@forge-local
claude plugin marketplace remove forge-local
```
