param(
    [Parameter(Mandatory=$true)][string]$GameDir,
    [Parameter(Mandatory=$true)][string]$OutputDir,
    [Parameter(Mandatory=$true)][string]$ExpectedCommit
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not $IsWindows) { throw 'Windows desktop test must run on Windows' }
if (-not [Environment]::UserInteractive) {
    Write-Output 'WIN_WINDOW_NOT_RUN: runner has no interactive desktop'
    exit 0
}
$game=(Resolve-Path -LiteralPath $GameDir).Path
$out=[IO.Path]::GetFullPath($OutputDir)
$null=New-Item -ItemType Directory -Force -Path $out
if ((Get-Content -Raw -LiteralPath (Join-Path $game 'commit.txt')).Trim() -cne $ExpectedCommit) { throw 'The desktop test did not receive the expected archive' }
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.ComponentModel;

public static class GameWindow {
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X,Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left,Top,Right,Bottom; }
  [StructLayout(LayoutKind.Sequential)] struct Mouse { public int dx,dy; public uint data,flags,time; public UIntPtr extra; }
  [StructLayout(LayoutKind.Sequential)] struct Key { public ushort vk,scan; public uint flags,time; public UIntPtr extra; }
  [StructLayout(LayoutKind.Explicit)] struct InputUnion {
    [FieldOffset(0)] public Mouse mouse;
    [FieldOffset(0)] public Key key;
  }
  [StructLayout(LayoutKind.Sequential)] struct Input { public uint type; public InputUnion data; }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hwnd, ref POINT pt);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll", SetLastError=true)] static extern uint SendInput(uint count, Input[] inputs, int size);
  static void Emit(Input a, Input b) {
    if (SendInput(2, new Input[]{a,b}, Marshal.SizeOf(typeof(Input))) != 2) {
      throw new Win32Exception(Marshal.GetLastWin32Error());
    }
  }
  public static void PressVirtualKey(uint vk) {
    // Dedicated arrows have the E0 prefix; VK mapping may choose the numpad.
    uint mapped;
    switch (vk) {
      case 0x25: mapped=0xe04b; break;
      case 0x26: mapped=0xe048; break;
      case 0x27: mapped=0xe04d; break;
      case 0x28: mapped=0xe050; break;
      default: mapped=MapVirtualKey(vk,4); break; // MAPVK_VK_TO_VSC_EX
    }
    ushort scan=(ushort)(mapped & 0xff);
    if (scan==0) throw new ArgumentException("No physical scan code");
    uint prefix=(mapped >> 8) & 0xff;
    uint flags=8u | (prefix==0xe0 ? 1u : 0u); // SCANCODE | optional EXTENDEDKEY
    var a = new Input { type=1, data=new InputUnion{key=new Key{scan=scan,flags=flags}} };
    var b = new Input { type=1, data=new InputUnion{key=new Key{scan=scan,flags=flags|2u}} };
    Emit(a,b);
  }
  public static void LeftButton(bool pressed) {
    var item = new Input {type=0,data=new InputUnion{mouse=new Mouse{flags=pressed ? 2u : 4u}}};
    if (SendInput(1,new Input[]{item},Marshal.SizeOf(typeof(Input))) != 1)
      throw new Win32Exception(Marshal.GetLastWin32Error());
  }
  public static void LeftClick() {
    Emit(new Input {type=0,data=new InputUnion{mouse=new Mouse{flags=2}}},
         new Input {type=0,data=new InputUnion{mouse=new Mouse{flags=4}}});
  }
}
'@
$null=[GameWindow]::SetProcessDPIAware()
$log=Join-Path $out 'game.log'
$profile=Join-Path $out 'profile'
$null=New-Item -ItemType Directory -Force -Path $profile
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=Join-Path $game 'CursedWatch.exe'
$start.WorkingDirectory=$game
$start.UseShellExecute=$false
$start.Environment['APPDATA']=$profile
foreach ($arg in '--resolution','960x704','--position','20,20','--audio-driver','Dummy','--log-file',$log) { $start.ArgumentList.Add($arg) }
$proc=[Diagnostics.Process]::Start($start)
$hwnd=[IntPtr]::Zero
function Confirm-Window {
    if ($proc.HasExited) { throw "Game exited before desktop verification (code $($proc.ExitCode))" }
    if (-not [GameWindow]::IsWindowVisible($hwnd)) { throw 'Game window is not visible' }
    [uint32]$owner=0
    $null=[GameWindow]::GetWindowThreadProcessId($hwnd,[ref]$owner)
    if ($owner -ne $proc.Id) { throw 'The selected window is not owned by the game' }
    if ([GameWindow]::GetForegroundWindow() -ne $hwnd) { throw 'The active window is not the game; input withheld' }
}

function Get-Geometry([bool]$AnySize=$false) {
    $rect=[GameWindow+RECT]::new()
    $pos=[GameWindow+POINT]::new()
    if (-not [GameWindow]::GetClientRect($hwnd,[ref]$rect) -or -not [GameWindow]::ClientToScreen($hwnd,[ref]$pos)) {
        throw 'Cannot locate the game client'
    }
    $w=$rect.Right-$rect.Left
    $h=$rect.Bottom-$rect.Top
    if (-not $AnySize -and ($w -ne 960 -or $h -ne 704)) { throw "Unexpected client size: ${w}x${h}" }
    [int[]]@($pos.X,$pos.Y,$w,$h)
}

function Await-Display([bool]$Fullscreen) {
    $limit=[DateTime]::UtcNow.AddSeconds(12)
    while ([DateTime]::UtcNow -lt $limit) {
        $rect=Get-Geometry $true
        $videos=@(Get-ChildItem -LiteralPath $profile -Filter 'display.cfg' -Recurse -File)
        $saved=$false
        if ($videos.Count -eq 1) {
            $value=if ($Fullscreen) {'true'} else {'false'}
            $saved=(Get-Content -Raw -LiteralPath $videos[0].FullName) -match "(?m)^fullscreen=$value\s*$"
        }
        $regular=($rect[2] -eq 960 -and $rect[3] -eq 704)
        if ($saved -and ($regular -ne $Fullscreen) -and ([GameWindow]::GetForegroundWindow() -eq $hwnd)) {
            Start-Sleep -Milliseconds 300
            Confirm-Window
            return
        }
        Start-Sleep -Milliseconds 160
    }
    throw "Display did not reach the requested fullscreen=$Fullscreen state with its saved preference"
}

function Send-Key([uint32]$Value) {
    Confirm-Window
    [GameWindow]::PressVirtualKey($Value)
    Start-Sleep -Milliseconds 175
}
function Send-Click([int]$X,[int]$Y) {
    Confirm-Window
    $rect=Get-Geometry
    if (-not [GameWindow]::SetCursorPos($rect[0]+$X,$rect[1]+$Y)) { throw 'Mouse did not reach client coordinates' }
    Start-Sleep -Milliseconds 70
    [GameWindow]::LeftClick()
    Start-Sleep -Milliseconds 215
}
function Save-Frame([string]$Name,[bool]$AnySize=$false) {
    Confirm-Window
    $rect=Get-Geometry $AnySize
    $bitmap=[Drawing.Bitmap]::new($rect[2],$rect[3])
    $dc=[Drawing.Graphics]::FromImage($bitmap)
    try {
        $dc.CopyFromScreen($rect[0],$rect[1],0,0,[Drawing.Size]::new($rect[2],$rect[3]))
        $bitmap.Save((Join-Path $out "$Name.png"),[Drawing.Imaging.ImageFormat]::Png)
    } finally { $dc.Dispose(); $bitmap.Dispose() }
}
function Assert-Color([string]$Frame,[int]$X,[int]$Y,[int[]]$Rgb,[int]$Seconds=4) {
    $until=[DateTime]::UtcNow.AddSeconds($Seconds)
    do {
        $im=[Drawing.Bitmap]::new((Join-Path $out "$Frame.png"))
        try { $p=$im.GetPixel($X,$Y) } finally { $im.Dispose() }
        if ([Math]::Abs($p.R-$Rgb[0])+[Math]::Abs($p.G-$Rgb[1])+[Math]::Abs($p.B-$Rgb[2]) -le 15) {
            return
        }
        if ([DateTime]::UtcNow -ge $until) { break }
        Start-Sleep -Milliseconds 250
        Save-Frame $Frame
    } while ($true)
    throw "$Frame did not show its expected UI at $X,$Y (got $($p.R),$($p.G),$($p.B))"
}
function Assert-HearthLight([string]$Frame) {
    $image=[Drawing.Bitmap]::new((Join-Path $out "$Frame.png"))
    $warm=0
    $cool=0
    try {
        for ($y=414;$y -lt 436;$y++) {
            for ($x=550;$x -lt 579;$x++) {
                $a=$image.GetPixel($x,$y)
                $b=$image.GetPixel($x-355,$y)
                $warm+=[int]$a.R-[int]$a.B
                $cool+=[int]$b.R-[int]$b.B
            }
        }
    } finally { $image.Dispose() }
    $count=22*29
    if ($warm/$count -lt 34 -or $cool/$count -gt -10) {
        throw "$Frame lost the warm candle pool or cold deck (warm=$warm cool=$cool)"
    }
}

function Count-Cue([string]$Frame,[bool]$Ring) {
    $im=[Drawing.Bitmap]::new((Join-Path $out "$Frame.png"))
    $hits=0
    try {
        if ($Ring) { $area=@(365,342,595,395) } else { $area=@(304,362,600,402) }
        for ($y=$area[1];$y -lt $area[3];$y++) {
            for ($x=$area[0];$x -lt $area[2];$x++) {
                $p=$im.GetPixel($x,$y)
                if ($Ring) {
                    $d=($x-480)*($x-480)+($y-452)*($y-452)
                    if ($d -ge 95*95 -and $d -le 105*105 -and $p.R -gt 98 -and $p.R-$p.G -gt 15 -and $p.G-$p.B -gt 17) { $hits++ }
                } elseif ($p.R -gt 164 -and $p.R-$p.G -gt 50 -and $p.G-$p.B -lt 38) { $hits++ }
            }
        }
        return $hits
    } finally { $im.Dispose() }
}

function Move-Mouse([int]$X,[int]$Y) {
    Confirm-Window
    $rect=Get-Geometry
    if (-not [GameWindow]::SetCursorPos($rect[0]+$X,$rect[1]+$Y)) { throw 'Mouse did not reach client coordinates' }
    Start-Sleep -Milliseconds 170
}
function Count-Changed([string]$Before,[string]$After,[int[]]$Box) {
    $a=[Drawing.Bitmap]::new((Join-Path $out "$Before.png"))
    $b=[Drawing.Bitmap]::new((Join-Path $out "$After.png"))
    $hits=0
    try {
        for ($y=$Box[1];$y -lt $Box[3];$y++) {
            for ($x=$Box[0];$x -lt $Box[2];$x++) {
                $p=$a.GetPixel($x,$y); $q=$b.GetPixel($x,$y)
                if ([Math]::Abs($p.R-$q.R)+[Math]::Abs($p.G-$q.G)+[Math]::Abs($p.B-$q.B) -gt 30) { $hits++ }
            }
        }
        return $hits
    } finally { $a.Dispose(); $b.Dispose() }
}

try {
    $limit=[DateTime]::UtcNow.AddSeconds(18)
    do {
        Start-Sleep -Milliseconds 250
        $proc.Refresh()
        if ($proc.HasExited) { throw "Windows export quit on launch (code $($proc.ExitCode))" }
        $hwnd=$proc.MainWindowHandle
    } until ($hwnd -ne [IntPtr]::Zero -or [DateTime]::UtcNow -ge $limit)
    if ($hwnd -eq [IntPtr]::Zero) { throw 'Windows export did not open a desktop window' }
    $null=[GameWindow]::SetForegroundWindow($hwnd)
    Start-Sleep -Milliseconds 700
    Save-Frame '01-title'
    Assert-Color '01-title' 384 481 @(212,163,102) 25
    Write-Output "WIN_WINDOW_STAGE: title hwnd=$hwnd pid=$($proc.Id) client=960x704"

    Send-Click 385 550
    Save-Frame '01c-title-settings'
    Assert-Color '01c-title-settings' 316 215 @(24,39,45)
    Send-Click 480 262 # Master
    Send-Key 0x28 # Ambience
    Send-Key 0x0d
    Send-Key 0x4D # Effects
    $titleSound=@(Get-ChildItem -LiteralPath $profile -Recurse -File -Filter audio.cfg)
    if ($titleSound.Count -ne 1) { throw 'Title settings must use the existing sound preference file' }
    $titleMix=Get-Content -Raw -LiteralPath $titleSound[0].FullName
    if ($titleMix -notmatch '(?m)^master=70\s*$' -or $titleMix -notmatch '(?m)^effects=70\s*$' -or $titleMix -notmatch '(?m)^ambient=false\s*$') {
        throw 'Title controls did not persist the three independent sound preferences'
    }
    Send-Click 480 421 # Display
    Await-Display $true
    Send-Key 0x7A # F11 returns to the window with settings still in front
    Await-Display $false
    Save-Frame '01d-settings-window-restored'
    Assert-Color '01d-settings-window-restored' 316 215 @(24,39,45)
    foreach ($cycle in 1..3) { Send-Key 0x56; Send-Key 0x4D }
    Send-Click 480 315 # Restore ambience for remaining smoke, not by editing the profile
    $titleMix=Get-Content -Raw -LiteralPath $titleSound[0].FullName
    if ($titleMix -notmatch '(?m)^master=100\s*$' -or $titleMix -notmatch '(?m)^effects=100\s*$' -or $titleMix -notmatch '(?m)^ambient=true\s*$') {
        throw 'Restoring sound did not use the same real title controls'
    }
    Send-Click 480 531 # Back
    Save-Frame '01e-settings-back'
    Assert-Color '01e-settings-back' 384 481 @(212,163,102)
    Send-Key 0x79 # F10
    Save-Frame '01f-settings-key'
    Assert-Color '01f-settings-key' 316 215 @(24,39,45)
    Send-Key 0x1B # Esc
    Save-Frame '01g-settings-escape'
    Assert-Color '01g-settings-escape' 384 481 @(212,163,102)
    Write-Output 'WIN_TITLE_SETTINGS_OK: physical mouse and keys managed audio and display before a run, then both Back paths restored the title'


    Send-Key 0x7A # F11
    Await-Display $true
    Save-Frame '01a-fullscreen-title' $true
    Send-Key 0x7A
    Await-Display $false
    Save-Frame '01b-window-restored'
    Assert-Color '01b-window-restored' 384 481 @(212,163,102)
    Write-Output 'WIN_WINDOW_STAGE: F11 entered fullscreen and restored the original window size'

    Send-Click 180 550
    Save-Frame '02-code'
    Assert-Color '02-code' 650 233 @(20,37,44)
    Send-Key 0x79 # F10 must not replace the focused code form
    Save-Frame '02a-code-keeps-focus'
    Assert-Color '02a-code-keeps-focus' 650 233 @(20,37,44)
    Send-Key 0x47 # G is not hexadecimal
    Send-Key 0x0d
    Save-Frame '03-code-rejected'
    $errorPixels=Count-Cue '03-code-rejected' $false
    if ($errorPixels -lt 20) { throw "Invalid code did not display its error ($errorPixels pixels)" }
    Send-Key 0x1b
    Save-Frame '04-code-cancelled'
    Assert-Color '04-code-cancelled' 384 481 @(212,163,102)
    Send-Key 0x54 # T
    Send-Key 0x31
    Send-Key 0x41
    Send-Key 0x0d
    Save-Frame '05-hearth'
    Assert-Color '05-hearth' 35 30 @(21,28,34)
    Start-Sleep -Seconds 3
    Save-Frame '06-wait'
    Assert-HearthLight '06-wait'
    Assert-Color '06-wait' 236 47 @(208,121,96)
    $mooringImage=[Drawing.Bitmap]::new((Join-Path $out '06-wait.png'))
    $deckWood=0
    try {
        for ($y=640;$y -lt 680;$y++) {
            for ($x=725;$x -lt 897;$x++) {
                $p=$mooringImage.GetPixel($x,$y)
                if ([Math]::Min($p.R,[Math]::Min($p.G,$p.B)) -ge 60) { $deckWood++ }
            }
        }
    } finally { $mooringImage.Dispose() }
    if ($deckWood -lt 175) { throw "Ferryman boat not visible in the water outside the fight ($deckWood pixels)" }
    Write-Output 'WIN_WINDOW_STAGE: ferry boat visible below the opening rail'
    $ring=Count-Cue '06-wait' $true
    if ($ring -lt 60) { throw "Hearth protection cue is not visible ($ring pixels)" }
    Send-Click 480 508 # world label at the safe hearth
    Save-Frame '07-name-book'
    Assert-Color '07-name-book' 806 228 @(21,33,38)
    Assert-Color '07-name-book' 608 306 @(23,35,39)
    Assert-Color '07-name-book' 608 379 @(23,35,39)
    Write-Output 'WIN_HEARTH_CLICK_OK: real mouse opens the world label without firing'
    Write-Output 'WIN_NAME_ROUTE_PREVIEW_OK: both live Book choices show the route preview'
    Send-Key 0x1b
    Save-Frame '08-book-closed'
    Assert-Color '08-book-closed' 35 30 @(21,28,34)
    Send-Key 0x42 # B, reopen after Escape
    Send-Click 480 508
    Save-Frame '08d-name-defer'
    Assert-Color '08d-name-defer' 35 30 @(21,28,34)
    Send-Key 0x42 # B, still undecided
    Save-Frame '08e-name-reopened'
    Assert-Color '08e-name-reopened' 806 228 @(21,33,38)
    Send-Click 460 392
    Save-Frame '08f-bridge-travel'
    Send-Key 0x42 # A decided name cannot reopen the book
    Save-Frame '08f-name-returned'
    Assert-Color '08f-name-returned' 35 30 @(21,28,34)
    $afterChoice=Count-Cue '08f-name-returned' $true
    if ($afterChoice -lt $ring/2) { throw 'Name Book choice fired weapon while returning to hearth' }
    Start-Sleep -Milliseconds 1200
    Save-Frame '08g-bridge-flat'
    $hingeBox=@(910,327,952,440)
    $unfolding=Count-Changed '08d-name-defer' '08f-bridge-travel' $hingeBox
    $settled=Count-Changed '08f-bridge-travel' '08g-bridge-flat' $hingeBox
    if ($unfolding -lt 85 -or $settled -lt 85) {
        throw "Bridge did not visibly move through three poses in the live Windows window ($unfolding/$settled)"
    }
    Write-Output "WIN_BRIDGE_FOLD_OK: real mouse return animated both steps ($unfolding/$settled pixels)"
    Write-Output 'WIN_WINDOW_STAGE: Name Book mouse defer and return; choice cannot reopen and does not fire'
    Send-Key 0x09 # Tab
    Save-Frame '08a-floor-chart-key'
    Assert-Color '08a-floor-chart-key' 150 153 @(21,33,38)
    Send-Key 0x1b
    Send-Click 846 60
    Save-Frame '08b-floor-chart-mouse'
    Assert-Color '08b-floor-chart-mouse' 150 153 @(21,33,38)
    Send-Click 720 557
    if ((Get-Clipboard -Raw) -cne '000000000000001A') { throw 'The chart did not copy the exact 64-bit Seed 1A' }
    Save-Frame '08bc-floor-chart-copied'
    Assert-Color '08bc-floor-chart-copied' 150 153 @(21,33,38)
    Write-Output 'WIN_CHART_COPY_OK: physical click copied Seed 1A and kept the chart open'

    Send-Click 478 600
    Save-Frame '08c-floor-chart-closed'
    Assert-Color '08c-floor-chart-closed' 35 30 @(21,28,34)
    $afterChart=Count-Cue '08c-floor-chart-closed' $true
    if ($afterChart -lt $ring/2) { throw 'Floor chart click fired weapon while returning to hearth' }
    Write-Output 'WIN_WINDOW_STAGE: floor chart via Tab and mouse; Escape and click closed without firing'
    Send-Click 500 250
    Save-Frame '09-combat'
    Assert-HearthLight '09-combat'
    Write-Output 'WIN_HEARTH_LIGHT_OK: warm pool and cool deck remain visible after the protection ring goes out'
    $cleared=Count-Cue '09-combat' $true
    if ($cleared -ge $ring/2) { throw "Mouse attack did not extinguish the hearth shelter ($ring -> $cleared pixels)" }
    Write-Output "WIN_WINDOW_STAGE: code, book, safe wait and mouse attack ($ring -> $cleared)"

    Send-Key 0x1b
    Save-Frame '10-pause'
    Assert-Color '10-pause' 310 230 @(33,27,42)
    Send-Click 480 470
    Save-Frame '11-controls'
    Assert-Color '11-controls' 238 193 @(33,27,42)
    Send-Key 0x1b
    Move-Mouse 16 16
    Save-Frame '12-controls-back'
    Assert-Color '12-controls-back' 310 230 @(33,27,42)
    Move-Mouse 480 422
    [GameWindow]::LeftButton($true)
    try { Move-Mouse 310 408 } finally { [GameWindow]::LeftButton($false) }
    Move-Mouse 16 16
    Save-Frame '12a-drag-cancel'
    if ((Count-Changed '12-controls-back' '12a-drag-cancel' @(390,414,568,436)) -ne 0) {
        throw 'Dragging away from effects changed the sound option'
    }
    Send-Click 480 422
    Move-Mouse 16 16
    Save-Frame '12b-effects'
    $changed=Count-Changed '12-controls-back' '12b-effects' @(390,414,568,436)
    if ($changed -lt 20) { throw "Effect volume label did not change ($changed pixels)" }
    Send-Click 480 322
    Move-Mouse 16 16
    Save-Frame '12ba-master-70'
    $changed=Count-Changed '12b-effects' '12ba-master-70' @(380,313,592,334)
    if ($changed -lt 18) { throw "Master volume label did not change ($changed pixels)" }
    $soundFiles=@(Get-ChildItem -LiteralPath $profile -Recurse -File -Filter audio.cfg)
    if ($soundFiles.Count -ne 1) { throw 'Expected one sound preference file in the isolated Windows profile' }
    $soundPath=$soundFiles[0].FullName
    $mix=Get-Content -Raw -LiteralPath $soundPath
    if ($mix -notmatch '(?m)^master=70\s*$' -or $mix -notmatch '(?m)^effects=70\s*$') {
        throw 'Mouse volume change did not preserve the effect level'
    }
    Send-Key 0x56 # V changes master only
    Save-Frame '12ba-master-40'
    $mix=Get-Content -Raw -LiteralPath $soundPath
    if ($mix -notmatch '(?m)^master=40\s*$' -or $mix -notmatch '(?m)^effects=70\s*$') {
        throw 'V did not independently save the master volume'
    }
    Write-Output 'WIN_WINDOW_STAGE: independent master volume via mouse and V, settings persisted to profile'
    Send-Click 480 617
    Await-Display $true
    Save-Frame '12bb-fullscreen-pause' $true
    Send-Key 0x7A
    Await-Display $false
    Save-Frame '12bc-windowed-pause'
    Assert-Color '12bc-windowed-pause' 310 230 @(33,27,42)
    Write-Output 'WIN_WINDOW_STAGE: display button in pause did not resume or leave the run'

    Send-Key 0x1b # Resume the first fight, then let enemies finish the run.
    Save-Frame '12c-defeat'
    Assert-Color '12c-defeat' 90 393 @(45,37,48) 55
    $defeatImage=[Drawing.Bitmap]::new((Join-Path $out '12c-defeat.png'))
    $defeatInk=0
    try {
        for ($y=264;$y -lt 285;$y++) {
            for ($x=82;$x -lt 405;$x++) {
                $p=$defeatImage.GetPixel($x,$y)
                if ($p.R -gt 185 -and $p.R-$p.G -gt 44 -and $p.G-$p.B -gt 16) { $defeatInk++ }
            }
        }
    } finally { $defeatImage.Dispose() }
    if ($defeatInk -lt 24) { throw "Live defeat did not draw the damage source ($defeatInk pixels)" }
    Write-Output 'WIN_WINDOW_STAGE: real defeat drew the cause above results'
    Set-Clipboard -Value 'defeat clipboard sentinel'
    Send-Click 551 360
    if ((Get-Clipboard -Raw) -cne '000000000000001A') { throw 'The defeat screen did not copy the exact Seed 1A' }
    Write-Output 'WIN_DEFEAT_COPY_OK: physical click copied the map from the defeat screen'

    Send-Click 220 403 # Retry the same seed from the defeat report.
    Save-Frame '12d-defeat-retry'
    Assert-Color '12d-defeat-retry' 35 30 @(21,28,34)
    if ((Count-Cue '12d-defeat-retry' $true) -lt $ring/2) { throw 'Retry did not reset the hearth or fired through the menu' }
    Write-Output 'WIN_WINDOW_STAGE: live defeat report and click retry, returned to the unengaged hearth'
    Send-Key 0x1b
    Send-Key 0x4A # J in pause must not trigger an attack on resume.
    Send-Key 0x1b
    Save-Frame '12da-j-still-safe'
    if ((Count-Cue '12da-j-still-safe' $true) -lt $ring/2) { throw 'Paused J fired when leaving pause' }
    Send-Key 0x4A # A fresh J tap now takes the safe circle away.
    Save-Frame '12db-j-combat'
    if ((Count-Cue '12db-j-combat' $true) -ge $ring/2) { throw 'Actual keyboard J did not start combat' }
    Write-Output 'WIN_KEYBOARD_COMBAT_OK: J attacked after Retry; pause did not queue it; mouse passed earlier'
    Assert-Color '12d-defeat-retry' 750 79 @(214,179,117)
    Send-Key 0x20 # Space uses dash once, outside the book and pause
    Save-Frame '12e-dash-cooling'
    Assert-Color '12e-dash-cooling' 750 79 @(76,65,56) 0
    Start-Sleep -Milliseconds 1700
    Save-Frame '12f-dash-ready'
    Assert-Color '12f-dash-ready' 750 79 @(214,179,117)
    Write-Output 'WIN_WINDOW_STAGE: real Space dash spends and refills the HUD gauge'
    Send-Key 0x1b

    Send-Key 0x28 # Down to master
    Send-Key 0x28 # Down to ambience
    Save-Frame '13-keyboard-focus'
    Assert-Color '13-keyboard-focus' 329 372 @(164,208,201)
    Send-Key 0x0d
    Save-Frame '13-keyboard-muted'
    $mix=Get-Content -Raw -LiteralPath $soundPath
    if ($mix -notmatch '(?m)^ambient=false\s*$') { throw 'Enter did not activate the focused ambience control' }
    if ((Count-Changed '13-keyboard-focus' '13-keyboard-muted' @(390,365,571,388)) -lt 20) {
        throw 'Keyboard ambience action did not visibly update its label'
    }
    Send-Key 0x26
    Send-Key 0x26
    Send-Key 0x26 # Wrap from Continue to Display
    Send-Key 0x0d
    Await-Display $true
    Send-Key 0x0d
    Await-Display $false
    Write-Output 'WIN_WINDOW_STAGE: display switched both ways from keyboard focus'
    Move-Mouse 480 523
    [GameWindow]::LeftClick()
    Start-Sleep -Milliseconds 60
    [GameWindow]::LeftClick()
    Start-Sleep -Milliseconds 400
    if ($proc.HasExited) { throw 'One double-click discarded the active run' }
    Write-Output 'WIN_PAUSE_POINTER_OK: drag cancelled, double-click remained at confirmation'
    Save-Frame '13-confirm-exit'
    Send-Key 0x26 # Up to Controls cancels the pending exit
    Save-Frame '13-keyboard-cancel-quit'
    if ((Count-Changed '13-confirm-exit' '13-keyboard-cancel-quit' @(320,554,633,576)) -lt 100) {
        throw 'Keyboard did not visibly cancel the exit confirmation'
    }
    Send-Key 0x28 # Down to Quit again
    Send-Key 0x0d
    if ($proc.HasExited) { throw 'First keyboard activation skipped confirmation' }
    Save-Frame '13-keyboard-confirm-quit'
    Send-Key 0x0d
    if (-not $proc.WaitForExit(8000) -or $proc.ExitCode -ne 0) { throw 'Second Enter did not close the game cleanly' }
    Write-Output 'WIN_WINDOW_STAGE: keyboard pause focus, ambience and safe two-press exit'
    if (-not (Test-Path -LiteralPath $log) -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|Parse Error|GDExtension missing|^ERROR:')) {
        throw 'Windows game log missing or contains an error'
    }
    Write-Output 'WIN_WINDOW_OK: real exported window; mouse, map validation, book, safe wait, combat, controls, effects, live defeat, click retry and confirmed quit'
} finally {
    if (-not $proc.HasExited) { $proc.Kill() }
    $proc.Dispose()
}
