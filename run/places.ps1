# Where a program ends: opened from the search in an empty workspace, closed to its icon and opened again in
# another one, gone without a word, busy while the workspace changes. Needs births.cs beside it.
param([string[]]$Exes = @('old', 'new'))
. ./certify-lib.ps1
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /out:births.exe births.cs
$menu = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs"; $sh = New-Object -ComObject WScript.Shell
$l = $sh.CreateShortcut("$menu\Slowpoke.lnk"); $l.TargetPath = "$Bin\births.exe"; $l.Arguments = 'slow-start "Born slow"'; $l.Save()
$l = $sh.CreateShortcut("$menu\Quickpoke.lnk"); $l.TargetPath = "$Bin\births.exe"; $l.Arguments = 'plain "Born quick"'; $l.Save()
function Type-It([string]$t) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds 600 }
function View { [int](((State).lines | Where-Object { $_ -match '^monitor' } | Select-Object -First 1) -replace '.*shows ', '') }
function Of([string]$title) { @((State).seats | Where-Object Title -eq $title)[0] }
function Handle([string]$title) { [Cert]::FindWindowW('Born', $title) }
function In-Sight($h) { $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); $r[0] -lt 1900 -and $r[2] -gt 20 -and $r[1] -lt 1060 -and $r[3] -gt 20 }
function Say([string]$what, [bool]$ok, $seen) { if ($ok) { $script:good++ } else { $script:bad++ }; "{0} | {1} | {2,-76} | {3}" -f $exe, $(if ($ok) { 'ok  ' } else { 'FAIL' }), $what, $seen }
function Born([string]$way, [string]$name) { $p = Start-Process ./births.exe -ArgumentList $way, "`"$name`"" -PassThru; Start-Sleep -Milliseconds 1800; $p }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
foreach ($exe in $Exes) {
  Copy-Item "$exe.exe" loomwm.exe -Force; Start-Loom; $good = 0; $bad = 0; Start-Sleep 2
  foreach ($name in 'quick', 'slow') {
    Loom workspace-2 800; Loom search 700; Type-It "${name}poke"; Tap 0x0D; Start-Sleep -Milliseconds 700; $then = View; Start-Sleep -Milliseconds 3300
    $s = Of "Born $name"; Say "a $name program from the search opens in the empty workspace where you are" ($then -eq 2 -and (View) -eq 2 -and $s.Space -eq 2 -and (Front) -eq "Born $name") "view $then then $(View), its workspace $($s.Space), keyboard on $(Front)"
    Get-Process births -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
  }
  Loom workspace-2 800; Loom search 700; Tap 0x1B; Start-Sleep 1; Say 'the search closed with Esc leaves you in the empty workspace' ((View) -eq 2) "view $(View), keyboard on $(Front)"
  Loom overview 1000; Tap 0x1B; Start-Sleep 1; Say 'and so does the overview' ((View) -eq 2) "view $(View), keyboard on $(Front)"
  Loom settings 900; Tap 0x1B; Start-Sleep 1; Say 'and the settings' ((View) -eq 2) "view $(View), keyboard on $(Front)"
  Tap 0x5B; Start-Sleep 2; Tap 0x1B; Start-Sleep -Milliseconds 1500; Say 'and the Start menu' ((View) -eq 2) "view $(View), keyboard on $(Front)"
  Chord @(0x5B) 0x41; Start-Sleep 2; $n = @((State).seats).Count; Tap 0x1B; Start-Sleep -Milliseconds 1500; Say 'and the quick settings, which have no place on the desk' ((View) -eq 2 -and $n -eq 2) "view $(View), $n seats, keyboard on $(Front)"

  Loom workspace-1 800; Loom focus-first 400; $p = Born 'plain' 'Born here'; $h = Handle 'Born here'; $was = (Of 'Born here').X
  [void][Cert]::ShowWindow($h, 0); Start-Sleep -Milliseconds 700; [void][Cert]::ShowWindow($h, 5); [void][Cert]::SetForegroundWindow($h); Start-Sleep -Milliseconds 1500
  Say 'hidden for a moment, it is where it was' ((Of 'Born here').X -eq $was -and (View) -eq 1) "was at $was, is at $((Of 'Born here').X)"
  [void][Cert]::ShowWindow($h, 0); Start-Sleep 3; $n = @((State).seats | Where-Object Title -eq 'Born here').Count; Loom workspace-3 900; [void][Cert]::ShowWindow($h, 5); [void][Cert]::SetForegroundWindow($h); Start-Sleep -Milliseconds 1500
  Say 'closed to its icon and opened again in another workspace, it opens there' ($n -eq 0 -and (View) -eq 3 -and (Of 'Born here').Space -eq 3 -and (Front) -eq 'Born here') "view $(View), its workspace $((Of 'Born here').Space), keyboard on $(Front)"
  [void][Cert]::ShowWindow($h, 6); Start-Sleep 3; Loom workspace-2 900; [void][Cert]::ShowWindow($h, 9); [void][Cert]::SetForegroundWindow($h); Start-Sleep -Milliseconds 1500
  Say 'one that was minimised is where it was' ((View) -eq 3 -and (Of 'Born here').Space -eq 3) "view $(View), its workspace $((Of 'Born here').Space)"
  Stop-Process $p -Force; Start-Sleep 1

  Loom workspace-1 800; $p = Born 'owned-by-hidden-plain' 'Born aside'; $n = @((State).seats | Where-Object Title -eq 'Born aside').Count; Loom focus-first 700
  [void][Cert]::PostMessageW((Handle 'Born aside'), 0x10, $Z, $Z); Start-Sleep 1; Loom focus-right 1200; $left = @((State).seats | Where-Object Title -eq 'Born aside').Count
  Say 'one that hangs from a hidden window leaves no trace when it closes' ($n -eq 1 -and $left -eq 0) "$n seat, then $left"
  Stop-Process $p -Force -ErrorAction SilentlyContinue; Start-Sleep 1

  foreach ($way in 'plain', 'fixed-size') {
    Loom workspace-1 800; $p = Born $way 'Born busy'; $h = Handle 'Born busy'; $kind = (Of 'Born busy').Kind
    Loom workspace-2 900; [void][Cert]::NtSuspendProcess($p.Handle); Loom workspace-1 1500; Loom focus-first 700; Loom focus-last 700; Loom workspace-1 700
    [void][Cert]::NtResumeProcess($p.Handle); Start-Sleep 3; $s = Of 'Born busy'; $after = In-Sight $h
    Loom workspace-2 900; Loom workspace-1 1200; $s2 = Of 'Born busy'
    Say "busy while the workspace changes, a $way one is where it was and the same" ($s.Kind -eq $kind -and $s2.Kind -eq $kind -and $s2.Y -lt 1080) "$kind, then $($s.Kind) want $($s.X),$($s.Y) real $($s.RX),$($s.RY) in sight $after; after another turn $($s2.Kind) want $($s2.X),$($s2.Y)"
    Stop-Process $p -Force; Start-Sleep 1
  }
  "$exe | $good ok, $bad failed"; Loom quit 2000
}
Stop-Process $forms; Remove-Item "$menu\Slowpoke.lnk", "$menu\Quickpoke.lnk"
