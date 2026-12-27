# SPDX-License-Identifier: Apache-2.0
# Compatibility wrapper for existing PowerShell setup commands.
[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet('Codex', 'Claude', 'Both')]
    [string]$Client = 'Codex',
    [switch]$PrepareOnly
)

$ErrorActionPreference = 'Stop'
$binary = if ($IsMacOS) { 'Studio' } else { 'Studio.exe' }
$studio = Join-Path $PSScriptRoot $binary
if (!(Test-Path -LiteralPath $studio -PathType Leaf)) {
    throw 'Build Studio before connecting the plugin.'
}
$options = @('--install-plugin', $Client.ToLowerInvariant())
if ($PrepareOnly) { $options += '--prepare-only' }
& $studio @options
if ($LASTEXITCODE) { throw "Plugin setup failed with exit code $LASTEXITCODE." }
