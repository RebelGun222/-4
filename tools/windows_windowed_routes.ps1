param(
    [Parameter(Mandatory=$true)][string]$GameDir,
    [Parameter(Mandatory=$true)][string]$OutputDir,
    [Parameter(Mandatory=$true)][string]$ExpectedCommit
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not $IsWindows -or -not [Environment]::UserInteractive) { throw 'This check needs an interactive Windows runner' }
$game=(Resolve-Path -LiteralPath $GameDir).Path
if ((Get-Content -Raw -LiteralPath (Join-Path $game 'commit.txt')).Trim() -cne $ExpectedCommit) { throw 'Wrong Windows build for full routes' }
$out=[IO.Path]::GetFullPath($OutputDir)
Add-Type -AssemblyName System.Drawing

# The test script bundled in the export generates ordinary movement, attack,
# interaction and menu inputs. It may not set HP, loot, cleared rooms, or exits.
foreach ($case in @(
    @{Fate='burn'; Route='1'; Mode='ledger'; Folder='burn'},
    @{Fate='return'; Route='2'; Mode='ledger'; Folder='return'},
    @{Fate='found'; Route='0'; Mode='ledger'; Folder='found'},
    @{Fate='return'; Route='2'; Mode='trial_brew'; Folder='brazier-brew'},
    @{Fate='return'; Route='2'; Mode='trial_pickup'; Folder='brazier-pickup'}
)) {
    $fate=$case.Fate
    $cap=Join-Path $out $case.Folder
    $profile=Join-Path $cap 'profile'
    $null=New-Item -ItemType Directory -Force -Path $profile
    $log=Join-Path $cap 'game.log'
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=Join-Path $game 'CursedWatch.exe'
    $start.WorkingDirectory=$game
    $start.UseShellExecute=$false
    $start.Environment['APPDATA']=$profile
    foreach ($arg in '--resolution','960x704','--position','20,20','--audio-driver','Dummy','--log-file',$log,
            '--script','res://tests/full_run_test.gd','--','1A',$cap,$case.Mode,$case.Route) {
        $start.ArgumentList.Add($arg)
    }
    $process=[Diagnostics.Process]::Start($start)
    try {
        if (-not $process.WaitForExit(95000)) { throw "Windowed route timed out: $fate" }
        if ($process.ExitCode -ne 0) { throw "Windowed route failed: $fate (exit $($process.ExitCode))" }
    } finally {
        if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
        $process.Dispose()
    }
    $trace=Get-Content -Raw -LiteralPath $log
    if ($trace -notmatch "(?m)^1A ${fate}: mode=win floor=3" -or $trace -notmatch "epilogue=${fate} expected=${fate}" -or
        $trace -match 'SCRIPT ERROR|(?m)^ERROR:') { throw "Unexpected windowed route outcome: $fate" }
    if ($fate -eq 'return' -and ($trace -notmatch 'COMBAT_HUD_OK: Darya' -or $trace -notmatch 'COMBAT_HUD_OK: Q keeps')) {
        throw "Darya's reward and the consumed-brew timer were not verified in the exported game"
    }
    if ($trace -notmatch "EPILOGUE_COPY_OK: $fate kept the final result and offered exact code 000000000000001A") {
        throw "The epilogue did not verify the actual seed clipboard: $fate"
    }
    Write-Output "WIN_EPILOGUE_COPY_OK: $fate confirmed exact code in the Windows clipboard"
    if ($case.Mode -eq 'ledger' -and $fate -ne 'found') {
        $inputMode=if ($fate -eq 'return') { 'mouse' } else { 'keyboard' }
        if ($trace -notmatch "VICTORY_REPLAY_OK: $fate via $inputMode kept exact map and allowed the opposite choice") {
            throw "Missing same-map replay after the Windows finale: $fate / $inputMode"
        }
        Write-Output "WIN_VICTORY_REPLAY_OK: $fate via $inputMode"
    }
    if ($trace -notmatch "FURNACE_ESCAPE_LIVE_OK: $fate had a nearby dry exit while threatened") {
        throw "No real Furnace escape warning shown: $fate"
    }
    Write-Output "WIN_FURNACE_ESCAPE_OK: $fate saw the exit direction in a native window"
    if ($trace -notmatch "SMITH_REPLY_OK: $fate" -or ($fate -eq 'return' -and $trace -notmatch 'DARYA_REPLY_OK:')) {
        throw "The exported window did not acknowledge the chosen name fate: $fate"
    }
    Write-Output "WIN_FORGE_DIALOGUE_OK: $fate reached the right optional reply without spending"
    if ($trace -notmatch 'WORKROOM_OK: forge' -or $trace -notmatch 'WORKROOM_OK: store') {
        throw "Workroom textures were not selected on the ordinary route: $fate"
    }
    if ($trace -notmatch 'BELL_BELFRY_OK: live strike shook salt behind the rail') {
        throw "The Salt Belfry did not react to a live ring: $fate"
    }
    Write-Output "WIN_BELL_BELFRY_OK: $fate triggered a live strike against the new backdrop"
    if ($trace -notmatch 'GATE_PASSAGE_OK: ordinary move crossed a signposted open threshold') {
        throw "No real pass through an open marked doorway: $fate"
    }
    if ($trace -notmatch "DECK_GATE_LIVE_OK: $fate removed the grille after combat") {
        throw "The first room did not open the physical grille after combat: $fate"
    }
    $grille=[Drawing.Bitmap]::new((Join-Path $cap 'deck-gate-barred.png'))
    try {
        $opening=[Drawing.Bitmap]::new((Join-Path $cap 'deck-gate-open.png'))
        try {
            $timber=0
            $changed=0
            for ($y=142;$y -lt 164;$y++) {
                for ($x=444;$x -lt 516;$x++) {
                    $a=$grille.GetPixel($x,$y)
                    $b=$opening.GetPixel($x,$y)
                    if ([Math]::Abs($a.R-$b.R)+[Math]::Abs($a.G-$b.G)+[Math]::Abs($a.B-$b.B) -gt 27) { $changed++ }
                    if ($b.R-$b.B -ge 17 -and $b.R -ge 70) { $timber++ }
                }
            }
            if ($changed -lt 600 -or $timber -lt 550) { throw "Gate timber was not uncovered in the Windows window: $fate ($changed/$timber pixels)" }
        } finally { $opening.Dispose() }
    } finally { $grille.Dispose() }
    Write-Output "WIN_DECK_GATE_OK: $fate uncovered timber at the same aperture ($changed/$timber pixels)"
    if ($trace -notmatch "SLUICE_DESCENT_OK: $fate descent available on the winning frame") {
        throw "The Salt descent did not release immediately: $fate"
    }
    $closedSluice=[Drawing.Bitmap]::new((Join-Path $cap 'sluice-panel-shut.png'))
    try {
        $openSluice=[Drawing.Bitmap]::new((Join-Path $cap 'sluice-panel-open.png'))
        try {
            $left=0
            $right=0
            $post=0
            for ($y=105;$y -lt 129;$y++) {
                for ($x=410;$x -lt 550;$x++) {
                    if (($x -ge 469 -and $x -lt 478) -or ($x -ge 486 -and $x -lt 496)) { continue }
                    $a=$closedSluice.GetPixel($x,$y)
                    $b=$openSluice.GetPixel($x,$y)
                    if ([Math]::Abs($a.R-$b.R)+[Math]::Abs($a.G-$b.G)+[Math]::Abs($a.B-$b.B) -le 35) {continue}
                    if ($x -lt 469) { $left++ }
                    elseif ($x -ge 496) { $right++ }
                    else { $post++ }
                }
            }
            if ($left -lt 600 -or $right -lt 550 -or $post -gt 30) {
                throw "Sluice leaves must rise around the fixed central post: $fate ($left/$right/$post pixels)"
            }
        } finally { $openSluice.Dispose() }
    } finally { $closedSluice.Dispose() }
    Write-Output "WIN_SLUICE_LIFT_OK: $fate lifted both leaves around the fixed post ($left/$right/$post pixels)"
    if ($trace -notmatch 'LIVE_FOOTSTEPS_OK: ordinary movement crossed the three floor materials') {
        throw "The exported game did not emit material footfalls on the real route: $fate"
    }
    if ($trace -notmatch 'SALT_ENTRY_OK' -or $trace -notmatch 'SALT_ENTRY_RESULT') {
        throw "Missing first salt fight check: $fate"
    }
    foreach ($formation in 'assay','drying') {
        if ($trace -notmatch "SALT_FORMATION_OK: $formation " -or
            $trace -notmatch "SALT_FORMATION_RESULT 1A $fate $formation ") {
            throw "Missing normal salt combat on Windows: $fate / $formation"
        }
    }
    Write-Output "WIN_SALT_FORMATIONS_OK: $fate fought both new arrangements and cleared their rooms"
    if ($trace -notmatch 'ASH_ENTRY_OK' -or $trace -notmatch 'ASH_ENTRY_RESULT') {
        throw "Missing first Underfloor fight check: $fate"
    }
    if ($trace -notmatch "ASH_VENT_BOTH_OK: $fate saw each warning and each alternating release") {
        throw "The exported game did not render two staggered vent phases: $fate"
    }
    Write-Output "WIN_ASH_VENTS_OK: $fate saw both independent warnings and discharges"
    if ($trace -notmatch "ASH_VENT_VOICE_OK: $fate heard distinct warning and release events on both sides") {
        throw "The two vent audio cues were not triggered in the native window: $fate"
    }
    Write-Output "WIN_ASH_VOICE_OK: $fate fired both pairs of sound cues"
    if ($trace -notmatch 'ASH_VISTA_LIVE_OK') { throw "Missing Underfloor exterior on real entry: $fate" }
    Write-Output "WIN_ASH_VISTA_OK: $fate entered the new foundation exterior in a native window"
    Write-Output "WIN_ASH_ENTRY_OK: $fate cleared shooter cover and melee flank in the exported game"
    Write-Output "WIN_SALT_ENTRY_OK: $fate cleared the new salt formation in the exported game"
    Write-Output "WIN_STEPS_OK: $fate real movement emitted all three floor materials"
    Write-Output "WIN_WORKROOM_OK: $fate selected both new workroom decks in the exported game"
    foreach ($tag in 'salt-formation-assay','salt-formation-drying','ash-vent-1','ash-vent-2','ash-entry','ash-entry-cleared','workroom-forge','workroom-store','furnace-escape-cue','exit-salt_cellars','exit-undercroft','exit-surface',"1A-$fate-bell-warning","1A-$fate-bell-impact","1A-$fate-victory") {
        $image=[Drawing.Bitmap]::new((Join-Path $cap "$tag.png"))
        try {
            if ($image.Width -ne 960 -or $image.Height -ne 704) {throw "Wrong window capture dimensions: $tag"}
        } finally { $image.Dispose() }
    }
    foreach ($material in 'oak','salt','ash') {
        if ($trace -notmatch "COVER_MATERIAL_OK: $fate $material ") {throw "Wrong timber in the native route: $fate / $material"}
        $cover=[Drawing.Bitmap]::new((Join-Path $cap "cover-$material.png"))
        try {
            if ($cover.Width -ne 960 -or $cover.Height -ne 704) {throw "Wrong cover frame dimensions: $material"}
        } finally { $cover.Dispose() }
    }
    Write-Output "WIN_COVER_MATERIALS_OK: $fate used wet oak, salt pine and scorched fir in the exported window"
    foreach ($material in 'salt_stone','charred_frame') {
        if ($trace -notmatch "DEEP_GATE_LIVE_OK: $fate crossed $material ") {throw "No native transition at $material"}
        $threshold=[Drawing.Bitmap]::new((Join-Path $cap "deep-gate-$material.png"))
        try {
            if ($threshold.Width -ne 960 -or $threshold.Height -ne 704) {throw "Wrong lower gate frame dimensions: $material"}
        } finally { $threshold.Dispose() }
    }
    Write-Output "WIN_DEEP_GATES_OK: $fate crossed both lower gate materials"
    $ending=[Drawing.Bitmap]::new((Join-Path $cap "1A-$fate-victory.png"))
    try {
        $light=0
        for ($y=293;$y -lt 345;$y++) {
            for ($x=631;$x -lt 689;$x++) {
                $p=$ending.GetPixel($x,$y)
                if ($p.R -gt 154 -and $p.R-$p.G -gt 25 -and $p.G-$p.B -gt 21) { $light++ }
            }
        }
        if ($light -lt 140) { throw "Missing the cabin window in the new surface ending: $fate ($light pixels)" }
    } finally { $ending.Dispose() }
    Write-Output "WIN_SURFACE_OK: $fate showed the lit cabin beyond the result panel"
    if ($case.Mode -in @('trial_brew','trial_pickup')) {
        if ($trace -notmatch 'GATE_KEY_OK: entered the marked cache and spent exactly one key') {
            throw 'An indicated key must open the cache and spend exactly once on entry'
        }
        Write-Output 'WIN_GATE_KEY_OK: indicated key opened the cache and was spent once'
        if ($trace -notmatch 'EMBER_FOLEY_OK: ignite \+ paid, no replay') { throw 'Brazier needs one start and one payout stream, not a replay' }
        if ($trace -notmatch 'ASH_CACHE_ART_OK: both props at the existing anchors') { throw 'Missing live ash cache props or heat states' }
        if ($trace -notmatch 'EMBER_PRIZE_OK: brew and four shards') { throw 'The brew choice did not pay the promised prize' }
        foreach ($tag in 'key-door-ready','ember-trial-offer','ember-trial-fight','ember-trial-done') {
            $battle=[Drawing.Bitmap]::new((Join-Path $cap "$tag.png"))
            try {
                if ($battle.Width -ne 960 -or $battle.Height -ne 704) {throw "Invalid Windows scene: $tag"}
            } finally { $battle.Dispose() }
        }
        Write-Output 'WIN_EMBER_PRIZE_OK: brew choice paid four shards and one brew, then reached the finale'
        if ($case.Mode -eq 'trial_pickup') {
            if ($trace -notmatch 'TRIAL_PICKUP_HUD_OK: coexisted with live warning, reversible E, unchanged enemies') {
                throw 'The combined footer and live weapon swap were not exercised in the exported fight'
            }
            $mixed=[Drawing.Bitmap]::new((Join-Path $cap 'trial-pickup-warning.png'))
            try {
                $reference=[Drawing.Bitmap]::new((Join-Path $cap 'trial-pickup-control.png'))
                try {
                    $inFight=0
                    $warningPixels=0
                    $warningDelta=0
                    $bottom=0
                    for ($y=149;$y -lt 610;$y+=2) {
                        for ($x=38;$x -lt 923;$x+=2) {
                            if ($x -ge 456 -and $x -lt 506 -and $y -ge 259 -and $y -lt 310) {continue}
                            $a=$mixed.GetPixel($x,$y); $b=$reference.GetPixel($x,$y)
                            if ([Math]::Abs($a.R-$b.R)+[Math]::Abs($a.G-$b.G)+[Math]::Abs($a.B-$b.B) -gt 12) { $inFight++ }
                        }
                    }
                    for ($y=637;$y -lt 665;$y++) {
                        for ($x=32;$x -lt 896;$x++) {
                            $a=$mixed.GetPixel($x,$y); $b=$reference.GetPixel($x,$y)
                            if ($b.R -gt 155 -and $b.G -gt 145) { $warningPixels++ }
                            if ([Math]::Abs($a.R-$b.R)+[Math]::Abs($a.G-$b.G)+[Math]::Abs($a.B-$b.B) -gt 12) { $warningDelta++ }
                        }
                    }
                    for ($y=674;$y -lt 700;$y++) {
                        for ($x=38;$x -lt 646;$x++) {
                            $a=$mixed.GetPixel($x,$y)
                            if ($a.R -gt 145 -and $a.G -gt 110 -and $a.R-$a.B -gt 42) { $bottom++ }
                        }
                    }
                    if ($inFight -gt 20 -or $warningPixels -lt 500 -or $warningDelta -gt 20 -or $bottom -lt 200) {
                        throw "The overlay changed the battle or erased the warning/comparison ($inFight/$warningPixels/$warningDelta/$bottom)"
                    }
                    Write-Output "WIN_TRIAL_PICKUP_HUD_OK: real warning pixels remained at the same positions and a separate E row was visible ($inFight/$warningPixels/$warningDelta/$bottom)"
                } finally { $reference.Dispose() }
            } finally { $mixed.Dispose() }
        }

    } else {
        Write-Output "WIN_ROUTE_OK: $fate reached the expected finale via all three labeled exits in a native window"
    }
}

# Same live crate before any attack, after one hit, and after destruction.
$cap=Join-Path $out 'cover'
$profile=Join-Path $cap 'profile'
$null=New-Item -ItemType Directory -Force -Path $profile
$log=Join-Path $cap 'game.log'
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=Join-Path $game 'CursedWatch.exe'
$start.WorkingDirectory=$game
$start.UseShellExecute=$false
$start.Environment['APPDATA']=$profile
foreach ($arg in '--resolution','960x704','--position','20,20','--audio-driver','Dummy','--log-file',$log,
        '--script','res://tests/cover_wear_test.gd','--',$cap) {
    $start.ArgumentList.Add($arg)
}
$process=[Diagnostics.Process]::Start($start)
try {
    if (-not $process.WaitForExit(35000)) { throw 'Windowed cover test timed out' }
    if ($process.ExitCode -ne 0) { throw "Windowed cover test failed ($($process.ExitCode))" }
} finally {
    if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
    $process.Dispose()
}
$trace=Get-Content -Raw -LiteralPath $log
if ($trace -notmatch 'COVER_WEAR_OK' -or $trace -match 'SCRIPT ERROR|Parse Error|(?m)^ERROR:') {
    throw 'Missing live cover-hit behavior in the exported game'
}
$imgA=[Drawing.Bitmap]::new((Join-Path $cap '01-whole.png'))
$imgB=[Drawing.Bitmap]::new((Join-Path $cap '02-split.png'))
$imgC=[Drawing.Bitmap]::new((Join-Path $cap '03-broken.png'))
try {
    foreach ($img in $imgA,$imgB,$imgC) {
        if ($img.Width -ne 960 -or $img.Height -ne 704) { throw 'Wrong cover capture dimensions' }
    }
    $wearPixels=0
    $breakPixels=0
    for ($y=316;$y -lt 354;$y++) {
        for ($x=147;$x -lt 181;$x++) {
            if ($imgA.GetPixel($x,$y).ToArgb() -ne $imgB.GetPixel($x,$y).ToArgb()) { $wearPixels++ }
            if ($imgB.GetPixel($x,$y).ToArgb() -ne $imgC.GetPixel($x,$y).ToArgb()) { $breakPixels++ }
        }
    }
    if ($wearPixels -lt 150 -or $breakPixels -lt 150) { throw "Expected clear wear and break pixels, got $wearPixels / $breakPixels" }
    Write-Output "WIN_COVER_OK: one live crate damaged, then destroyed ($wearPixels / $breakPixels pixels)"
} finally {
    $imgA.Dispose(); $imgB.Dispose(); $imgC.Dispose()
}

# Play both supply choices in the exported game and exercise the separate E swap and a revisit.
$cap=Join-Path $out 'pier-supplies'
$profile=Join-Path $cap 'profile'
$null=New-Item -ItemType Directory -Force -Path $profile
$log=Join-Path $cap 'game.log'
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=Join-Path $game 'CursedWatch.exe'
$start.WorkingDirectory=$game
$start.UseShellExecute=$false
$start.Environment['APPDATA']=$profile
foreach ($arg in '--resolution','960x704','--position','20,20','--audio-driver','Dummy','--log-file',$log,
        '--script','res://tests/cache_choice_test.gd','--',$cap) {
    $start.ArgumentList.Add($arg)
}
$process=[Diagnostics.Process]::Start($start)
try {
    if (-not $process.WaitForExit(60000)) { throw 'Windowed supplies test timed out' }
    if ($process.ExitCode -ne 0) { throw "Windowed supplies test failed ($($process.ExitCode))" }
} finally {
    if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
    $process.Dispose()
}
$trace=Get-Content -Raw -LiteralPath $log
foreach ($choice in 'charm','brew') {
    if ($trace -notmatch "PIER_SUPPLY_OK: 1A $choice E swap and reentry kept trays empty" -or $trace -match 'SCRIPT ERROR|(?m)^ERROR:') {
        throw "No verified choice, swap and reentry in the Windows export: $choice"
    }
}
$seen=[Drawing.Bitmap]::new((Join-Path $cap 'cache-brew.png'))
try {
    $spent=[Drawing.Bitmap]::new((Join-Path $cap 'cache-empty.png'))
    try {
        if ($seen.Width -ne 960 -or $seen.Height -ne 704 -or $spent.Width -ne 960 -or $spent.Height -ne 704) {
            throw 'Wrong supply window capture dimensions'
        }
        $difference=0
        for ($y=373;$y -lt 405;$y++) {
            for ($x=539;$x -lt 561;$x++) {
                $old=$seen.GetPixel($x,$y)
                $new=$spent.GetPixel($x,$y)
                if ([Math]::Abs($old.R-$new.R)+[Math]::Abs($old.G-$new.G)+[Math]::Abs($old.B-$new.B) -gt 25) { $difference++ }
            }
        }
        if ($difference -lt 170) { throw "The bottle did not disappear from the native game view ($difference pixels)" }
    } finally { $spent.Dispose() }
} finally { $seen.Dispose() }
Write-Output "WIN_PIER_SUPPLY_OK: both F choices, E swap, reentry and visible item removal ($difference pixels)"
