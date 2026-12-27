# SPDX-License-Identifier: Apache-2.0
# Stage a local plugin with absolute paths so host caches and spaces in paths are safe.
[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet('Codex', 'Claude', 'Both')]
    [string]$Client = 'Codex',
    [switch]$PrepareOnly
)

$ErrorActionPreference = 'Stop'
$nodeName = if ($IsMacOS) { 'node' } else { 'node.exe' }
$node = (Get-Command $nodeName -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
if ([int]((& $node -p 'process.versions.node').Split('.')[0]) -lt 20) {
    throw 'Install Node.js 20 or newer and reopen PowerShell.'
}
$binary = if ($IsMacOS) { 'Studio' } else { 'Studio.exe' }
$studio = Join-Path $PSScriptRoot $binary
if (!(Test-Path -LiteralPath $studio -PathType Leaf)) {
    $build = if ($IsMacOS) { './build.sh' } else { '.\build.ps1' }
    throw "Run $build before connecting Studio."
}
$source = Join-Path $PSScriptRoot 'integrations'
$server = (Resolve-Path -LiteralPath "$source/server.mjs").Path
$market = Join-Path $PSScriptRoot '.deps/forge-marketplace'
$plugin = Join-Path $market 'plugins/blood-forge'
foreach ($folder in $plugin, "$market/.agents/plugins", "$market/.claude-plugin") {
    $null = New-Item -ItemType Directory -Path $folder -Force
}
foreach ($dir in '.codex-plugin','.claude-plugin','skills') {
    Copy-Item -LiteralPath "$source/plugin/$dir" -Destination $plugin -Recurse -Force
}
Copy-Item -LiteralPath "$source/codex-marketplace.json" -Destination "$market/.agents/plugins/marketplace.json" -Force
Copy-Item -LiteralPath "$source/claude-marketplace.json" -Destination "$market/.claude-plugin/marketplace.json" -Force
Copy-Item -LiteralPath "$PSScriptRoot/LICENSE" -Destination $plugin -Force
$configuration = @{mcpServers=@{'blood-forge'=@{command=$node; args=@($server)}}} | ConvertTo-Json -Depth 6
[IO.File]::WriteAllText("$plugin/.mcp.json", $configuration, [Text.UTF8Encoding]::new($false))
if ($PrepareOnly) {
    Write-Output $market
    return
}

function Invoke-ForgeClient {
    param([string]$Program, [string[]]$Options)
    & $Program @Options
    if ($LASTEXITCODE -ne 0) { throw "$Program $Options failed with exit code $LASTEXITCODE" }
}
if ($Client -in 'Codex','Both') {
    Invoke-ForgeClient codex @('plugin','marketplace','add',$market)
    Invoke-ForgeClient codex @('plugin','add','blood-forge@forge-local')
}
if ($Client -in 'Claude','Both') {
    Invoke-ForgeClient claude @('plugin','validate',$market)
    Invoke-ForgeClient claude @('plugin','validate',$plugin)
    Invoke-ForgeClient claude @('plugin','marketplace','add',$market)
    Invoke-ForgeClient claude @('plugin','install','blood-forge@forge-local')
}
Write-Output "Connected $Client to $PSScriptRoot. Open a new session to use Blood Forge."
