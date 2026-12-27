# Offline text-to-speech bridge for Windows. Render speech and the phoneme
# timestamps in the same 16 kHz clock, then convert to Forge fractional frames.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z][A-Za-z0-9_-]{0,39}$')][string]$Name,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Text,
    [string]$Directory = "$PSScriptRoot/../characters",
    [string]$Voice,
    [ValidateRange(-10,10)][int]$Rate = 0,
    [ValidateRange(1,120)][int]$Fps = 30,
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$folder = (Resolve-Path -LiteralPath $Directory).Path
$wave = Join-Path $folder "$Name.wav"
$part = Join-Path $folder "$Name.parts"
if (!$Force -and ((Test-Path -LiteralPath $wave) -or (Test-Path -LiteralPath $part))) {
    throw 'Choose a new name or pass -Force to overwrite both output files.'
}
# System.Speech provides IPA strings, sometimes with a combining tie bar.
# Use numeric keys so the script works with legacy Windows file encodings.
$ipa = @{
    '4'='SIL'; '32'='SIL'; '97'='AA'; '593'='AA'; '230'='AE'; '652'='AH'; '601'='AH'
    '596'='AO'; '97-650'='AW'; '97-117'='AW'; '97-105'='AY'; '97-618'='AY'
    '603'='EH'; '604'='ER'; '605'='ER'; '602'='ER'; '101-105'='EY'; '101-618'='EY'
    '618'='IH'; '105'='IY'; '111'='OW'; '111-650'='OW'; '596-105'='OY'; '596-618'='OY'
    '650'='UH'; '117'='UW'; '98'='B'; '116-643'='CH'; '100'='D'; '240'='DH'
    '102'='F'; '103'='G'; '609'='G'; '104'='HH'; '100-658'='JH'; '107'='K'; '108'='L'
    '109'='M'; '110'='N'; '331'='NG'; '112'='P'; '114'='R'; '633'='R'; '635'='R'
    '115'='S'; '643'='SH'; '116'='T'; '952'='TH'; '118'='V'; '119'='W'; '106'='Y'
    '122'='Z'; '658'='ZH'
}
$fallback = 'REST','AA','AA','OH','EH','R','EE','OO','OH','AA','OH','AA','AA','R','LN','SZ','CH','TH','FV','TD','KG','MBP'
$tag = [Guid]::NewGuid().ToString('N')
$speaker = [System.Speech.Synthesis.SpeechSynthesizer]::new()
try {
    if ($Voice) {$speaker.SelectVoice($Voice)}
    $speaker.Rate = $Rate
    $format = [System.Speech.AudioFormat.SpeechAudioFormatInfo]::new(16000,
        [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen,
        [System.Speech.AudioFormat.AudioChannel]::Mono)
    $speaker.SetOutputToWaveFile($wave,$format)
    Register-ObjectEvent -InputObject $speaker -EventName PhonemeReached -SourceIdentifier "ph$tag"
    Register-ObjectEvent -InputObject $speaker -EventName VisemeReached -SourceIdentifier "vi$tag"
    $speaker.Speak($Text)
    $speaker.SetOutputToNull()
    $events = @{}
    foreach ($event in @(Get-Event -SourceIdentifier "vi$tag" -ErrorAction SilentlyContinue)) {
        $item = $event.SourceEventArgs
        $ms = $item.AudioPosition.TotalMilliseconds
        $events[$ms] = @('viseme',$fallback[$item.Viseme])
    }
    foreach ($event in @(Get-Event -SourceIdentifier "ph$tag" -ErrorAction SilentlyContinue)) {
        $item = $event.SourceEventArgs
        $code = [int[]][char[]]($item.Phoneme.Replace([string][char]865,'').Replace([string][char]860,'')) -join '-'
        if ($ipa.ContainsKey($code)) {$events[$item.AudioPosition.TotalMilliseconds] = @('phoneme',$ipa[$code])}
    }
    if ($events.Count -lt 2) {throw 'The selected voice did not provide speech timing events.'}
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($wave))
    try {
        $reader.BaseStream.Position=12
        $size=0
        while ($reader.BaseStream.Position+8 -le $reader.BaseStream.Length) {
            $id=[Text.Encoding]::ASCII.GetString($reader.ReadBytes(4))
            $length=$reader.ReadUInt32()
            if ($id -eq 'data') {$size=$length; break}
            $reader.BaseStream.Position+=($length+($length%2))
        }
    } finally {$reader.Dispose()}
    if (!$size) {throw 'Empty WAV data'}
    $total=$size/32.0
    $times = @($events.Keys | Where-Object {$_ -lt $total} | Sort-Object) + @($total)
    $rows = @('Parts/2',"# $($speaker.Voice.Name) at $Fps fps. $($Text -replace '[\r\n]+',' ')", "voice $Name.wav fps=$Fps")
    $culture = [Globalization.CultureInfo]::InvariantCulture
    for ($i=0; $i -lt $times.Count-1; $i++) {
        $cue = $events[$times[$i]]
        $first = ($times[$i]*$Fps/1000.0).ToString('0.#####',$culture)
        $last = ($times[$i+1]*$Fps/1000.0).ToString('0.#####',$culture)
        $rows += "$($cue[0]) $first $last $($cue[1])"
    }
    $rows | Set-Content -LiteralPath $part -Encoding utf8
    Write-Output "$Name at $Fps fps. $($times.Count-1) cues, $total ms. Add 'use $Name.parts' to your recipe."
} finally {
    foreach ($id in "ph$tag","vi$tag") {
        Unregister-Event -SourceIdentifier $id -ErrorAction SilentlyContinue
        Remove-Event -SourceIdentifier $id -ErrorAction SilentlyContinue
    }
    $speaker.Dispose()
}
