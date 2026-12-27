# Windows x64. Run from PowerShell. Only the process environment is changed.
[CmdletBinding()]
param([switch]$Preview)

$ErrorActionPreference = 'Stop'
$oldPath = $env:Path
$oldDb = $env:BLOOD_DB
Push-Location $PSScriptRoot
try {
    if (-not (Get-Command blood.exe -ErrorAction SilentlyContinue)) {
        $env:Path = "$HOME\AppData\Local\Programs\Blood\bin;$env:Path"
    }
    if (-not (Get-Command blood.exe -ErrorAction SilentlyContinue)) {
        throw 'Install Blood 0.0.24 for Windows x64 first.'
    }
    if (-not $env:BLOOD_DB) {
        $env:BLOOD_DB = Join-Path $env:TEMP 'blood-forge-dev-db'
    }
    New-Item -ItemType Directory -Force .deps/bin | Out-Null
    if (-not (Get-Command clang.exe -ErrorAction SilentlyContinue)) {
        $candidates = @(
            "$env:ProgramFiles\LLVM\bin",
            "${env:ProgramFiles(x86)}\Microsoft Visual Studio\2022\BuildTools\VC\Tools\Llvm\x64\bin",
            "$env:ProgramFiles\Unity\Hub\Editor\*\Editor\Data\PlaybackEngines\WebGLSupport\BuildTools\Emscripten\llvm"
        )
        $clang = Get-Item -Path ($candidates | ForEach-Object { "$_\clang.exe" }) -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if (-not $clang) { throw 'Install LLVM with clang and lld-link or put them on PATH.' }
        $env:Path = "$($clang.DirectoryName);$env:Path"
    }
    if (-not (Get-Command lld-link.exe -ErrorAction SilentlyContinue)) {
        # LLVM's multi-call driver chooses the MSVC-compatible mode by executable name.
        $llvm = Split-Path (Get-Command clang.exe).Source
        if (-not (Test-Path "$llvm\lld.exe")) { throw "Missing lld.exe in $llvm" }
        Copy-Item -LiteralPath "$llvm\lld.exe" -Destination .deps/bin/lld-link.exe -Force
        $env:Path = "$PSScriptRoot\.deps\bin;$env:Path"
    }

    $zip = 'raylib-6.2_win64_msvc16'
    if (-not (Test-Path ".deps/$zip/lib/raylib.lib")) {
        $url = "https://github.com/raysan5/raylib/releases/download/6.2/$zip.zip"
        if (-not (Test-Path -LiteralPath .deps/raylib.zip)) {
            Invoke-WebRequest -Uri $url -OutFile .deps/raylib.zip -UseBasicParsing
        }
        $sha = '8467b5dd6db4d7ab942f3148a3d30d93be6ed9b2fab88069d177e59604268ebd'
        if ((Get-FileHash .deps/raylib.zip).Hash -ne $sha) { throw 'Raylib SHA-256 mismatch.' }
        Expand-Archive .deps/raylib.zip -DestinationPath .deps -Force
    }
    blood --version
    blood check
    if ($LASTEXITCODE) { throw 'Blood check failed' }
    blood test
    if ($LASTEXITCODE) { throw 'Blood tests failed' }
    blood lint
    if ($LASTEXITCODE) { throw 'Blood lint failed' }
    blood build -o Studio.exe
    if ($LASTEXITCODE) { throw 'Close any running Studio window and check build diagnostics.' }
    if ($Preview) {
        .\Studio.exe --preview
        if ($LASTEXITCODE) { throw 'Preview failed' }
    }
} finally {
    $env:Path = $oldPath
    $env:BLOOD_DB = $oldDb
    Pop-Location
}
