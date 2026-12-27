# SPDX-License-Identifier: Apache-2.0
# Render into a fresh folder so a preview never overwrites a working clip.
[CmdletBinding()]
param(
    [switch]$Cycles,
    [switch]$Draft,
    [switch]$Video,
    [string]$Blender
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$studio = (Resolve-Path -LiteralPath "$root/Studio.exe").Path
$recipe = (Resolve-Path -LiteralPath "$root/characters/Sauron.forge").Path
if ($Draft -and !$Cycles) { throw 'Use -Draft with -Cycles.' }
if ($Cycles) {
    if (!$Blender) {
        $Blender = (Get-Command blender.exe -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1).Source
    }
    if (!$Blender) {
        $Blender = Get-ChildItem "$env:ProgramFiles/Blender Foundation/*/blender.exe" -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
    }
    if (!$Blender) { throw 'Install Blender 5.3 or pass -Blender with the executable path.' }
    $Blender = (Resolve-Path -LiteralPath $Blender).Path
}
if ($Video) {
    $ffmpeg = (Get-Command ffmpeg -CommandType Application | Select-Object -First 1).Source
}
function Invoke-SampleStudio {
    & $studio --character $recipe --pose @args
    if ($LASTEXITCODE) { throw "Studio capture failed ($LASTEXITCODE) $args" }
}
$run = 'Sauron-' + [guid]::NewGuid().ToString('N').Substring(0,10)
$out = (New-Item -ItemType Directory -Path "$root/exports/$run").FullName
Copy-Item -LiteralPath "$root/characters/Sauron.pose" -Destination $out
Push-Location -LiteralPath $out
try {
    Invoke-SampleStudio --sheet --export
    Invoke-SampleStudio --preview
    if ($Cycles) {
        $options = @('--background','--factory-startup','--python-exit-code','1',
            '--python',"$PSScriptRoot/render-sauron.py",'--',$out)
        if ($Draft) { $options += '--draft' }
        & $Blender @options
        if ($LASTEXITCODE) { throw 'Cycles render failed.' }
    }
    if ($Video) {
        $frames = (New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) $run)).FullName
        Copy-Item -LiteralPath "$out/Sauron.pose" -Destination $frames
        Push-Location -LiteralPath $frames
        try {
            foreach ($clip in 'motion','turntable') {
                $prefix = if ($clip -eq 'motion') { 'motion' } else { 'turn' }
                Invoke-SampleStudio "--$clip"
                & $ffmpeg -v error -n -framerate 30 -i "Sauron-$prefix-%d.png" -an -c:v libx264 -crf 15 -preset fast -pix_fmt yuv420p -movflags +faststart "$out/Sauron-$clip.mp4"
                if ($LASTEXITCODE) { throw "Encoding $clip failed." }
            }
        } finally {
            Pop-Location
            if ((Split-Path $frames -Leaf) -eq $run -and (Split-Path $frames -Parent) -eq [IO.Path]::GetTempPath().TrimEnd('\','/')) {
                Remove-Item -LiteralPath $frames -Recurse -Force
            }
        }
    }
    Write-Output "Rendered sample in $out"
} finally {
    Pop-Location
}
