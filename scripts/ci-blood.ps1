# SPDX-License-Identifier: Apache-2.0
# Return a verified, local toolchain directory without changing the machine PATH.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = '0.0.24'
$name = "blood-$version-windows-x86_64"
$hash = '4ccd1918b849cb54553112a2b00e8241a4e9b2b5f195dd6adef20937a86e1ab2'
$cache = (New-Item -ItemType Directory -Force -Path "$root/.deps").FullName
$archive = "$cache/$name.zip"
if (!(Test-Path -LiteralPath $archive)) {
    Invoke-WebRequest -Uri "https://github.com/anomalyco/blood/releases/download/v$version/$name.zip" -OutFile $archive -UseBasicParsing
}
if ((Get-FileHash -LiteralPath $archive).Hash -ne $hash) { throw 'Blood SHA-256 mismatch.' }
$install = Join-Path $cache $name
Expand-Archive -LiteralPath $archive -DestinationPath $install -Force
(Get-Item -LiteralPath "$install/bin/blood.exe").DirectoryName
