# SPDX-License-Identifier: Apache-2.0
# Package committed sources and the Windows application in a fresh staging area.
[CmdletBinding()]
param(
    [switch]$SkipBuild,
    [string]$MediaDirectory
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if ($MediaDirectory) { $media = (Resolve-Path -LiteralPath $MediaDirectory).Path }
function Test-ForgeLayout {
    param([string]$Folder, [switch]$Archive, [switch]$Portable)
    $flags = @()
    if ($Archive) { $flags += '--archive' }
    if ($Portable) { $flags += '--portable' }
    & node "$Folder/scripts/check-layout.mjs" @flags
    if ($LASTEXITCODE) { throw "Layout check failed in $Folder" }
}

$work = $null
Push-Location -LiteralPath $root
try {
    if (!(Test-Path -LiteralPath "$root/.git")) { throw 'Run packaging from a Git checkout of Blood Forge.' }
    $pending = git status --porcelain
    if ($LASTEXITCODE -or $pending) { throw 'Use a clean checkout for packaging.' }
    $tree = git rev-parse 'HEAD^{tree}'
    if ($LASTEXITCODE) { throw 'A committed Git checkout is required.' }
    Test-ForgeLayout $root
    if (!$SkipBuild) { & "$root/build.ps1" }
    if (!(Test-Path -LiteralPath "$root/Studio.exe")) { throw 'Build Studio before packaging.' }

    $version = [regex]::Match((Get-Content -Raw package.blood), 'version:\s*"([0-9]+\.[0-9]+\.[0-9]+)"').Groups[1].Value
    if (!$version) { throw 'Missing package version' }
    $tag = "Blood-Forge-$version"
    $work = (New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ('ForgeKit-' + [guid]::NewGuid().ToString('N')))).FullName
    $srcZip = "$work/$tag-source.zip"
    $binZip = "$work/$tag-windows-x64.zip"

    # Archive just the tree. Git metadata, global configuration and local exports stay private.
    git archive --format=zip --prefix=blood-forge/ "--output=$srcZip" $tree
    if ($LASTEXITCODE) { throw 'Source export failed.' }
    Expand-Archive -LiteralPath $srcZip -DestinationPath "$work/source"
    $src = "$work/source/blood-forge"
    Test-ForgeLayout $src -Archive

    $stage = (New-Item -ItemType Directory -Path "$work/portable").FullName
    foreach ($part in 'docs','integrations','scripts','characters') {
        Copy-Item -LiteralPath "$src/$part" -Destination $stage -Recurse
    }
    foreach ($file in 'AGENTS.md','CLAUDE.md','LICENSE','THIRD_PARTY.md','README.md','Open Sauron.cmd','connect.ps1') {
        Copy-Item -LiteralPath "$src/$file" -Destination $stage
    }
    Copy-Item -LiteralPath "$root/Studio.exe" -Destination $stage
    $guide = Get-Content -LiteralPath "$stage/README.md" -Raw -Encoding utf8
    $prompt = [regex]::Match($guide, '(?s)## Agent quick start.*?\x60{3}text\r?\n(.*?)\r?\n\x60{3}').Groups[1].Value
    if (!$prompt) { throw 'Missing agent quick start in README.md' }
    @(
        "Blood Forge $version for Windows x64"
        ''
        'Extract this entire archive to a writable folder.'
        'Run Open Sauron.cmd to resume a working pose or Studio.exe for the bundled clip.'
        'Press Tab and Enter to play. See docs/guides/EDITOR.md for controls.'
        ''
        'To start with an agent, open this folder in Codex or Claude Code and paste the prompt below.'
        ''
        $prompt
        ''
        'See LICENSE and THIRD_PARTY.md. The Sauron sample is unofficial fan work.'
    ) | Set-Content -LiteralPath "$stage/START.txt" -Encoding utf8
    if ($MediaDirectory) {
        $assets = New-Item -ItemType Directory -Path "$stage/examples"
        foreach ($file in 'Sauron-hero.png','Sauron-helm.png','Sauron-motion.mp4','Sauron-turntable.mp4','Sauron.blend') {
            Copy-Item -LiteralPath "$media/$file" -Destination $assets.FullName
        }
    }
    # Export only the bundled frame-zero pose. Never take an artist's session files.
    Push-Location -LiteralPath $stage
    try {
        & "$stage/Studio.exe" --export
        if ($LASTEXITCODE) { throw 'Sample export failed.' }
    } finally { Pop-Location }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($stage, $binZip)
    $probe = "$work/test"
    Expand-Archive -LiteralPath $binZip -DestinationPath $probe
    Test-ForgeLayout $probe -Archive -Portable
    Push-Location -LiteralPath $probe
    try {
        $sample = & "$probe/Studio.exe" --check | ConvertFrom-Json
        if ($LASTEXITCODE -or !$sample.valid -or $sample.keys -ne 5) { throw 'Invalid packaged sample' }
        $manifest = & "$probe/Studio.exe" --install-plugin both --prepare-only
        if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$manifest/plugins/blood-forge/.mcp.json")) { throw 'Missing MCP transport' }
        & node integrations/test.mjs
        if ($LASTEXITCODE) { throw 'Packaged MCP checks failed.' }
    } finally { Pop-Location }

    $dest = (New-Item -ItemType Directory -Force -Path "$root/dist").FullName
    $sums = foreach ($zip in $srcZip,$binZip) {
        $file = Copy-Item -LiteralPath $zip -Destination $dest -PassThru -Force
        $digest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        "$digest  $($file.Name)"
    }
    $sums | Set-Content -LiteralPath "$dest/SHA256SUMS.txt" -Encoding ascii
    Write-Output "Verified $tag in $dest"
    $sums
} finally {
    Pop-Location
    if ($work -and (Split-Path $work -Leaf) -match '^ForgeKit-[0-9a-f]{32}$' -and
        (Split-Path $work -Parent) -eq [IO.Path]::GetTempPath().TrimEnd('\','/')) {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
