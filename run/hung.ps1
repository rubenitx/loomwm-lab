# How long the main loop takes to answer beside programs that do not answer, slow ones, and a busy
# computer. Needs lib.ps1 beside it as certify-lib.ps1.
param([switch]$OnlyBusy)
. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-Content "$env:TEMP\cert-full.ps1" @'
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object System.Windows.Forms.Form; $f.Text = 'Full'; $f.FormBorderStyle = 'None'; $f.StartPosition = 'Manual'; $f.Bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 2000; $t.Add_Tick({ $t.Stop(); $f.FormBorderStyle = 'None'; $f.Bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds }); $t.Start()
[System.Windows.Forms.Application]::Run($f)
'@
Set-Content "$env:TEMP\cert-dlg.ps1" @'
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object System.Windows.Forms.Form; $f.Text = 'Owner'
$d = New-Object System.Windows.Forms.Form; $d.Text = 'Owned'
$f.Add_Shown({ $d.Show($f) })
[System.Windows.Forms.Application]::Run($f)
'@
$others = Forms 'C1,C2,C3'
Start-Loom
[Cert]::Start()
function Battery([string]$case) {
  foreach ($c in 'focus-left', 'focus-right', 'focus-first', 'move-right', 'move-left', 'focus-last', 'width-next', 'wide', 'wide', 'workspace-2', 'workspace-1', 'mosaic', 'mosaic', 'float', 'float', 'overview', 'overview', 'search', 'search', 'settings', 'settings', 'clock', 'clock', 'stack', 'unstack', 'center', 'pocket', 'pocket', 'pause', 'pause', 'reload', 'move-to-workspace-2', 'workspace-2', 'move-to-workspace-1') {
    [Cert]::Doing = "$case $c"; Loom $c 350
  }
  [Cert]::Doing = "$case icons"
  foreach ($p in @((State).press | Where-Object Tap -match '^Tap\.Window')) { Click $p.X $p.Y; Start-Sleep -Milliseconds 400 }
}
function Measure-Case([string]$case, [scriptblock]$during) {
  if ($OnlyBusy -and $case -notmatch 'busy|nothing|settings') { return }
  [Cert]::Forget()
  & $during
  Start-Sleep 1
  [Cert]::Report($case)
  [Cert]::Worst(6)
}
function Hang($p) { [void][Cert]::NtSuspendProcess($p.Handle) }
function Wake($p) { [void][Cert]::NtResumeProcess($p.Handle) }
Measure-Case 'nothing odd' { Battery 'plain' }
$p = Forms 'H1,H2'; Start-Sleep 2
Measure-Case 'hung, in sight' { Hang $p; Start-Sleep 6; Battery 'hung-in-sight'; Wake $p }
Start-Sleep 2
Loom focus-last; Loom move-to-workspace-2; Loom workspace-1
Measure-Case 'hung, out of sight' { Hang $p; Start-Sleep 6; Battery 'hung-away'; Wake $p }
Stop-Process $p; Start-Sleep 1; Loom workspace-1
$p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-full.ps1" -PassThru; Start-Sleep 5
Measure-Case 'hung, in full screen' { Hang $p; Start-Sleep 6; Battery 'hung-full'; Wake $p }
Stop-Process $p; Start-Sleep 1; Loom workspace-1
$p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-dlg.ps1" -PassThru; Start-Sleep 5
Measure-Case 'hung, with a dialog' { Hang $p; Start-Sleep 6; Battery 'hung-dialog'; Wake $p }
Stop-Process $p; Start-Sleep 1; Loom workspace-1
$p = Forms 'Dragged'; Start-Sleep 2
Measure-Case 'hung, being dragged' {
  $h = [Cert]::FindWindowW([NullString]::Value, 'Dragged'); [void][Cert]::SetForegroundWindow($h); Start-Sleep 1
  $w = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $w)
  Move-To ($w[0] + 200) ($w[1] + 12); Button 2; Move-To ($w[0] + 260) ($w[1] + 80); Hang $p; Start-Sleep 6
  foreach ($i in 1..20) { Move-To (300 + 60 * $i) 400 }; Button 4; Start-Sleep 1; Battery 'hung-dragged'; Wake $p
}
Stop-Process $p; Start-Sleep 1
$p = Forms 'Slow1,Slow2' 3000; Start-Sleep 4
Measure-Case 'three seconds to answer each message' { Battery 'slow' }
Stop-Process $p; Start-Sleep 1
$p = Forms 'H1,H2'; Start-Sleep 2
Measure-Case 'hung from the start of loomwm' { Loom quit 2000; Hang $p; Start-Sleep 6; Start-Loom $null; [Cert]::Forget(); Battery 'hung-at-start'; Wake $p }
Stop-Process $p; Start-Sleep 1
$kinds = [ordered]@{ 'taskbar hidden' = "[taskbar]`nstyle = `"hidden`""; 'taskbar back' = '[look]'; 'natural scroll' = "[input]`nnatural_scroll = true"; 'a remap' = "[input]`nremap = { capslock = `"ctrl`" }"; 'a double tap' = "[input]`ndouble_tap = { ctrl = `"search`" }"; 'none of those' = '[look]'; 'gap' = "[layout]`ngap = 30"; 'light' = "[look]`nappearance = `"light`""; 'usual' = '[look]'; 'another key' = "[keys]`nmod = `"ctrl+alt`""; 'usual again' = '[look]'; 'a rule' = "[[rule]]`napp = `"powershell.exe`"`nfloating = true"; 'no rule' = '[look]' }
foreach ($k in $kinds.Keys) { Measure-Case "settings: $k" { [Cert]::Doing = $k; Set-Content $Toml $kinds[$k]; Start-Sleep 2 } }
function Busy {
  $script:jobs = @()
  foreach ($i in 1..[Environment]::ProcessorCount) { $script:jobs += Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-Command', 'while(1){}' -PassThru }
  $script:jobs += Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-Command', '$b = [byte[]]::new(64MB); while(1){ [IO.File]::WriteAllBytes("$env:TEMP\cert-disk", $b) }' -PassThru
}
foreach ($round in 1..3) {
  Measure-Case "busy, starting $round" { [Cert]::Doing = 'jobs starting'; Busy; Start-Sleep 5 }
  Measure-Case "processor and disk busy $round" { Battery 'busy' }
  $jobs | Stop-Process; Start-Sleep 3
}
[Cert]::Stop()
Loom quit 2000
Stop-Process $others
