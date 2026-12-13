param(
    [Parameter(Mandatory=$true)][string]$GameDir,
    [Parameter(Mandatory=$true)][string]$OutputDir,
    [Parameter(Mandatory=$true)][string]$ExpectedCommit
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
if (-not $IsWindows -or -not [Environment]::UserInteractive) { throw 'Wide output needs an interactive Windows session' }
$game=(Resolve-Path -LiteralPath $GameDir).Path
if ((Get-Content -Raw -LiteralPath (Join-Path $game 'commit.txt')).Trim() -cne $ExpectedCommit) { throw 'Wrong export for wide window test' }
$out=[IO.Path]::GetFullPath($OutputDir)
$profile=Join-Path $out 'profile'
$null=New-Item -ItemType Directory -Force -Path $profile
$log=Join-Path $out 'game.log'
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=Join-Path $game 'CursedWatch.exe'
$start.WorkingDirectory=$game
$start.UseShellExecute=$false
$start.Environment['APPDATA']=$profile
foreach ($arg in '--resolution','1000x620','--position','5,25','--audio-driver','Dummy','--log-file',$log,
        '--script','res://tests/wide_world_test.gd','--',$out,'1000x620') {
    $start.ArgumentList.Add($arg)
}
$process=[Diagnostics.Process]::Start($start)
try {
    if (-not $process.WaitForExit(30000)) { throw 'The wide exported window did not finish the layout and pointer checks' }
    if ($process.ExitCode -ne 0) { throw "Wide test exited with code $($process.ExitCode)" }
} finally {
    if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
    $process.Dispose()
}
$trace=Get-Content -Raw -LiteralPath $log
if ($trace -notmatch 'WIDE_WORLD_OK: native \(1000, 620\) image' -or $trace -match 'SCRIPT ERROR|(?m)^ERROR:') {
    throw 'The Windows export did not verify wide and compact layout'
}
Write-Output 'WIN_WIDE_WORLD_OK: the exported 1000x620 window drew both side bands and restored compact layout without losing Book input'
