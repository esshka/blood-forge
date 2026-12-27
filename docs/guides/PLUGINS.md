# Connect Blood Forge to Codex or Claude Code

Follow the [agent quick start](../../README.md#agent-quick-start) to install the plugin for your client and ask for a first preview.

Both clients launch `Studio --mcp` and share the [authoring skill](../../integrations/plugin/skills/forge/SKILL.md). The [Model Context Protocol](https://modelcontextprotocol.io/specification/2025-06-18/basic/transports) server runs inside Studio and exchanges JSON over standard input and output. It needs no network listener, API token or JavaScript runtime. Your AI client manages its own model connection and permissions.

## Install

Extract the Windows ZIP or [build Studio](../../README.md#quick-start). Run one command from the project folder with the selected client CLI on your PATH.

| Client | Windows · PowerShell | macOS · Terminal |
| --- | --- | --- |
| Codex | `.\Studio.exe --install-plugin codex` | `./Studio --install-plugin codex` |
| Claude Code | `.\Studio.exe --install-plugin claude` | `./Studio --install-plugin claude` |
| Both | `.\Studio.exe --install-plugin both` | `./Studio --install-plugin both` |

Studio registers the local marketplace `forge-local` and installs `blood-forge@forge-local` in the selected user profile. Open a new session after installation. If the tools are missing, restart the client and check its plugin settings.

Append `--prepare-only` to any command to generate the marketplace without running client commands. Studio prints the marketplace path under `.deps`. The generated `plugins/blood-forge/.mcp.json` contains the absolute path to Studio with `["--mcp"]` as its arguments. Studio looks for `characters/` beside its executable even when the client opens a different workspace.

If you move the project or upgrade from the Node.js bridge, [disconnect](#disconnect) the old installation and run the command above again. Existing PowerShell scripts can still use `.\connect.ps1` as a wrapper.

## First preview

For the [quick start](../../README.md#agent-quick-start), call `forge_catalog` to confirm the connected project. Read `forge_schema` for the available controls and joints. Use `forge_check` with the edits below, omitting `view`. Verify `valid`, `frame`, `params.crown` and `angles.head_turn`. Send the same edits to `forge_preview` with `view` set to `timeline` and show the returned PNG.

If the client needs a new session, use the CLI from the project root. Both examples copy the bundled pose into a fresh folder under `exports/` and leave the working pose untouched.

**macOS Terminal**

```sh
(
  set -e
  mkdir -p exports
  out=$(mktemp -d "$PWD/exports/preview-XXXXXX")
  cp characters/Sauron.pose "$out/"
  cd "$out"
  set -- --character ../../characters/Sauron.forge --pose --frame 22 --param crown=51 --joint head_turn=15
  ../../Studio --schema
  ../../Studio "$@" --check
  ../../Studio "$@" --timeline --preview
  echo "$PWD/Sauron-editor.png"
)
```

**Windows PowerShell**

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

Studio checks recipes in the server process. It runs renders, exports and visible windows in separate processes with independent working folders. It cannot read unsaved edits in another window. Save changes in Studio before using them elsewhere. Keep the source recipe and parts alongside exported snapshots when moving a project. Review the recipe's contents before sharing JSON or images with an AI service.

## Verify

Run `./Studio --check` on macOS or `.\Studio.exe --check` on Windows to validate the bundled recipe. To test the server directly, send one JSON request per line to `Studio --mcp`. Requests are limited to 1 MiB each.

```sh
echo '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | ./Studio --mcp
```

Developers can also run the transport tests with Node.js 20+ from a built checkout.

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
