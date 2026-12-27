# Render the same face camera as Studio, then mux the local dialogue track.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Character,
    [string]$Destination,
    [string]$Preset,
    [string]$Pose,
    [switch]$FullBody,
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
$studio = (Resolve-Path -LiteralPath "$PSScriptRoot/../Studio.exe").Path
$ffmpeg = (Get-Command ffmpeg -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$recipe = (Resolve-Path -LiteralPath $Character).Path
$options = @('--character',$recipe)
if ($Preset) {$options += @('--preset',(Resolve-Path -LiteralPath $Preset).Path)}
$actor = & $studio @options --check
if ($LASTEXITCODE) {throw "$actor"}
$name = ($actor | ConvertFrom-Json).name
if (!$Destination) {$Destination = Join-Path $PWD "$name-dialogue.mp4"}
$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if ([IO.Path]::GetExtension($target) -ne '.mp4') {throw 'Expected an MP4 destination'}
if ((Test-Path -LiteralPath $target) -and !$Force) {throw 'Output exists. Pass -Force or choose another destination.'}
$work = New-Item -ItemType Directory -Force -Path "$PSScriptRoot/../.deps/dialogue-$name"
if ($Pose) {
    Copy-Item -LiteralPath $Pose -Destination (Join-Path $work.FullName "$name.pose") -Force
    $options += '--pose'
}
Push-Location $work.FullName
try {
    $raw = & $studio @options --check
    if ($LASTEXITCODE) {throw "$raw"}
    $clip = ($raw | ConvertFrom-Json).dialogue
    if (!$clip.voice) {throw 'The recipe needs a voice Name.wav declaration'}
    $audio = Join-Path (Split-Path -Parent $recipe) $clip.voice
    $prefix = $name
    if (!$FullBody) {
        $options += '--face-view'
        $prefix += '-face'
    }
    & $studio @options --motion
    if ($LASTEXITCODE) {throw 'Failed to capture motion'}
    $culture = [Globalization.CultureInfo]::InvariantCulture
    $length = ($clip.captureFrames/30.0).ToString('0.########',$culture)
    $forward = ($clip.duration/([double]$clip.fps*$clip.speed)).ToString('0.########',$culture)
    $pitch = [int](48000*$clip.speed*$clip.fps/$clip.voiceFps)
    $filter = "aresample=48000,asetrate=$pitch,aresample=48000,atrim=duration=$forward,apad"
    & $ffmpeg -v error -y -framerate 30 -i "$prefix-motion-%d.png" -i $audio -t $length -af $filter -c:a aac -b:a 96k -c:v libx264 -crf 15 -preset fast -vf format=yuv420p -movflags +faststart $target
    if ($LASTEXITCODE) {throw 'FFmpeg failed'}
    Write-Output "$target ($($clip.captureFrames) frames at 30 fps, $length seconds)"
} finally {
    Pop-Location
}
