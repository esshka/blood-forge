# End-to-end checks run in a separate directory so authoring files are never replaced.
[CmdletBinding()]
param([switch]$Render, [switch]$VoiceTest)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$binary = if ($IsMacOS) { 'Studio' } else { 'Studio.exe' }
$studio = (Resolve-Path -LiteralPath "$root/$binary").Path
$work = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ("BloodForge-" + [guid]::NewGuid().ToString('N')))
Push-Location $work.FullName
try {
    function Invoke-WorkshopStudio {
        & $studio @args
        if ($LASTEXITCODE -ne 0) { throw "Studio failed ($LASTEXITCODE) $args" }
    }
    $schema = (Invoke-WorkshopStudio --schema | ConvertFrom-Json).forge2
    if ($schema.header -ne 'Forge/2' -or $schema.sockets -notcontains 'torso' -or !$schema.shapes.loft) {
        throw 'Missing Forge/2 schema'
    }
    # Recreate a checkout with only the bundled files and a clean session.
    $null = New-Item -ItemType Directory -Path characters
    foreach ($asset in 'Sauron.forge','BaradDur.parts','Sauron.pose') {
        Copy-Item -LiteralPath "$root/characters/$asset" -Destination characters
    }
    $default = Invoke-WorkshopStudio --check | ConvertFrom-Json
    if (!$default.valid -or $default.name -ne 'Sauron' -or $default.keys -ne 5 -or $default.frame -ne 0) {
        throw 'Wrong default actor or clip'
    }
    Invoke-WorkshopStudio --export
    $start = (Get-FileHash Sauron.obj).Hash

    # Verify both ends of the recipe controls and the bundled pose in isolation.
    $recipe = "characters/Sauron.forge"
    Copy-Item "characters/Sauron.pose" Sauron.pose -Force
    $guard = Invoke-WorkshopStudio --character $recipe --pose --check | ConvertFrom-Json
    if (!$guard.valid -or $guard.keys -ne 5 -or $guard.controls.Count -ne 10 -or
        !($guard.equipped | Where-Object { $_.part -eq 'mace' -and $_.socket -eq 'right_hand' })) {
        throw 'Missing guard clip, control or weapon mount'
    }
    foreach ($limit in 'low','high') {
        $settings = foreach ($knob in $guard.controls) {
            '--param'
            "$($knob.key)=$([string]$knob.$limit)"
        }
        $variant = Invoke-WorkshopStudio --character $recipe --pose @settings --check | ConvertFrom-Json
        if (!$variant.valid) { throw "Invalid Sauron recipe at $limit limits" }
    }
    $poses = foreach ($frame in 0,45,90) {
        Invoke-WorkshopStudio --character $recipe --pose --frame $frame --export
        (Get-FileHash Sauron.obj).Hash
    }
    if ($start -ne $poses[0] -or $poses[0] -eq $poses[1] -or $poses[0] -ne $poses[2]) { throw 'Broken Sauron guard loop' }
    Write-Output 'Sauron controls, mace and loop passed.'

    Invoke-WorkshopStudio --param crown=48 --frame 27 --joint head_turn=10 --snapshot --export
    $saved = (Get-FileHash Sauron.obj).Hash
    Invoke-WorkshopStudio --preset Sauron.params --load --pose --export
    if ((Get-FileHash Sauron.obj).Hash -ne $saved -or $saved -eq $start) { throw 'Snapshot mismatch' }
    foreach ($bad in 'crown=54','flanges=7.5','unknown=0','train=nan') {
        $message = & $studio --param $bad --check
        if ($LASTEXITCODE -ne 2 -or !$message) { throw "Accepted $bad" }
    }
    if ($Render) {
        Invoke-WorkshopStudio --preview
        if ((Get-Item Sauron-editor.png).Length -lt 1024) { throw 'Empty preview' }
    }

    # Check the first self-contained recipe in each guide without distributing extra assets.
    foreach ($guide in 'DSL','PROCEDURAL','GEOMETRY','TAILORING','DYNAMICS','HAIR','FACES','DIALOGUE') {
        $doc = Get-Content -Raw -Encoding utf8 -LiteralPath "$root/docs/reference/$guide.md"
        $block = [regex]::Match($doc, '(?ms)^Forge/[23]\r?\nname=[^\r\n]+.*?(?=^\x60{3})')
        if (!$block.Success) { throw "Missing recipe in $guide" }
        $block.Value.TrimEnd() | Set-Content -Encoding utf8 -LiteralPath Test.forge
        $model = Invoke-WorkshopStudio --character Test.forge --check | ConvertFrom-Json
        if (!$model.valid -or $model.bones -ne 52) { throw "Invalid $guide recipe" }
        $id = $model.name
        foreach ($control in $model.controls) {
            foreach ($value in $control.low,$control.high) {
                $sample = Invoke-WorkshopStudio --character Test.forge --param "$($control.key)=$([string]$value)" --check | ConvertFrom-Json
                if (!$sample.valid) { throw "Invalid $guide $($control.key)=$value" }
            }
        }
        $shot = @('--character','Test.forge','--frame','17','--joint','head_turn=9')
        if ($guide -eq 'FACES') { $shot += @('--blend','greeting=72') }
        Invoke-WorkshopStudio @shot --snapshot --export
        $expected = (Get-FileHash "$id.obj").Hash
        Invoke-WorkshopStudio --character Test.forge --load --pose --export
        if ((Get-FileHash "$id.obj").Hash -ne $expected) { throw "$guide reload changed geometry" }
        [string[]]$alter = switch ($guide) {
            'GEOMETRY' { '--param','seed=98' }
            'DYNAMICS' { '--no-physics' }
            'HAIR' { '--param','drop=60' }
            'DIALOGUE' { '--no-dialogue' }
            'FACES' { '--param','slant=14' }
            'TAILORING' { '--param','rows=0' }
            'PROCEDURAL' { '--param','spikes=13' }
            'DSL' { '--joint','left_elbow_bend=9' }
        }
        Invoke-WorkshopStudio @shot @alter --export
        if ((Get-FileHash "$id.obj").Hash -eq $expected) { throw "$guide ignored $alter" }
        if ($guide -eq 'TAILORING') {
            Invoke-WorkshopStudio --character Test.forge --patterns
            $cut = (Get-FileHash "$id-patterns.svg").Hash
            Invoke-WorkshopStudio @shot --patterns
            if ((Get-FileHash "$id-patterns.svg").Hash -ne $cut) { throw 'Pose changed the rest cut' }
        }
        if ($Render) {
            Invoke-WorkshopStudio @shot --onion --preview
            if ((Get-Item "$id-editor.png").Length -lt 1024) { throw "Empty $guide preview" }
        }
        Write-Output "$guide recipe passed."
    }

    if ($VoiceTest) {
        & "$PSScriptRoot/New-Dialogue.ps1" -Directory $work.FullName -Name Bridge -Text 'My lips move.'
        'Forge/3','name=Bridge','use Bridge.parts' | Set-Content -LiteralPath Bridge.forge -Encoding utf8
        $trial = Invoke-WorkshopStudio --character Bridge.forge --check | ConvertFrom-Json
        if (!$trial.valid -or $trial.dialogue.cues -lt 3) { throw 'TTS bridge failed' }
    }

    # Invalid declarations must never overwrite the previous successful export.
    $before = (Get-FileHash Sauron.obj).Hash
    $broken = @(
        'face iris pupil=1.2','face nose level=4','expression 1 joy=20','blink 2 duration=1','face lips color=missing',
        'voice Missing.wav','voice ../test.wav','say 0 XZ:2','phoneme 5 2 M','autoblink jitter=0.8',
        'microsaccades amplitude=-1','look_at 0 right_hand weight=2','feeling 5 9 ghost=50',
        'fabric silk mass=0','solver substeps=20','simulate cloak missing','wind 1 0 0 gust=2','ribbon cloth back silk'
    )
    foreach ($bad in 'braid hair fabric=missing','tail hair count=0','curl hair radius=-2','strand hair via=0,3','bangs hair width=1 width=2') {
        $broken += "part cut`n$bad`nend`ngroom cut"
    }
    foreach ($bad in 'profile 10 1 5 2',"profile 5 1 99 1`nplates gold 10 1 3","profile 5 1 90 1`nfolds 3.5 1 1 0") {
        $broken += "part coat`npattern sleeves cloth`n$bad`nend`nend`nwear coat"
    }
    foreach ($bad in @(
        'extrude gold 1 0 0 3 3 0 3 3 0','sweep gold 12 0 0 0 1 0 0 0 1','surface cloth 5 5 open 0 0 0',
        "bevel 2 4`nbox gold 0 0 0 2 2 1`nend","mirror t`ncrystal gold 1 2`nend","subtract gold 16`ncrystal gold 2 3`nend"
    )) {
        $broken += "part badge`n$bad`nend`nequip badge chest"
    }
    foreach ($bad in $broken) {
        'Forge/3','name=Sauron',$bad | Set-Content -LiteralPath Invalid.forge -Encoding utf8
        $diagnostic = & $studio --character Invalid.forge --export
        if ($LASTEXITCODE -ne 2 -or !$diagnostic -or (Get-FileHash Sauron.obj).Hash -ne $before) {
            throw "Invalid declaration failed unsafely. $bad"
        }
    }
    Write-Output "$($broken.Count) invalid declarations rejected."

    # Supply an entirely new library, swap one shape, then introduce an error.
    'Forge/2','name=Probe','use Local.parts','equip charm head' | Set-Content Probe.forge -Encoding utf8
    'Parts/1','part charm','box steel 0 12 10 3 1 1','end' | Set-Content Local.parts -Encoding utf8
    $box = Invoke-WorkshopStudio --character Probe.forge --check | ConvertFrom-Json
    'Parts/1','part charm','oval gold 0 12 10 3 1 1','end' | Set-Content Local.parts -Encoding utf8
    $oval = Invoke-WorkshopStudio --character Probe.forge --check | ConvertFrom-Json
    if ($oval.vertices -eq $box.vertices -or $oval.mail_links -ne 0) { throw 'Library change ignored' }
    'Parts/1','part charm','oval gold 0 12 10 0 1 1','end' | Set-Content Local.parts -Encoding utf8
    $diagnostic = & $studio --character Probe.forge --check
    if ($LASTEXITCODE -ne 2 -or $diagnostic -notmatch 'Local.parts line 3') { throw 'Missing part diagnostic' }
    Write-Output 'External library and diagnostics passed.'
} finally {
    Pop-Location
    if ($work.Parent.FullName -eq [IO.Path]::GetTempPath().TrimEnd('\','/') -and $work.Name -match '^BloodForge-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $work.FullName -Recurse -Force
    }
}
