# The maximise button and a double click on the title bar, with the mouse, of windows that have been open for a while.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Z -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c); [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(System.IntPtr h, int a, int[] r, int n); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h);'
Start-Loom
function Seen($h) { $r = [int[]]::new(4); [void][Z.U]::DwmGetWindowAttribute($h, 9, $r, 16); $r }
function Edge([string]$what, $h) { $r = Seen $h; "{0,-44} seen {1},{2} {3}x{4} zoomed={5}" -f $what, $r[0], $r[1], ($r[2] - $r[0]), ($r[3] - $r[1]), [Z.U]::IsZoomed($h) }
$forms = Forms 'Z1,Z2'
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$list = @(
  @{ n = 'form'; h = { [Cert]::FindWindowW([NullString]::Value, 'Z2') }; b = 69; y = 15 },
  @{ n = 'notepad'; go = { Start-Process notepad }; h = { [Cert]::FindWindowW('Notepad', [NullString]::Value) }; b = 69; y = 15 },
  @{ n = 'explorer'; go = { Start-Process explorer C:\Windows }; h = { [Cert]::FindWindowW('CabinetWClass', [NullString]::Value) }; b = 69; y = 15 },
  @{ n = 'edge'; go = { Start-Process $edge '--no-first-run', '--new-window', 'about:blank' }; h = { [Cert]::FindWindowW('Chrome_WidgetWin_1', [NullString]::Value) }; b = 69; y = 15 })
foreach ($x in $list) {
  if ($x.go) { & $x.go; Start-Sleep 7 }
  $h = & $x.h
  if ($h -eq [IntPtr]::Zero) { "no $($x.n)"; continue }
  [void][Cert]::SetForegroundWindow($h); Start-Sleep 7
  Edge "$($x.n)" $h
  foreach ($i in 1, 2) { $r = Seen $h; Click ($r[2] - $x.b) ($r[1] + $x.y); foreach ($ms in 300, 500, 1200) { Start-Sleep -Milliseconds $ms; Edge "$($x.n) button #$i +$ms" $h }; Start-Sleep 5 }
  foreach ($i in 1, 2) { $r = Seen $h; Click ($r[0] + 420) ($r[1] + 9); Button 2; Button 4; foreach ($ms in 300, 500, 1200) { Start-Sleep -Milliseconds $ms; Edge "$($x.n) double click #$i +$ms" $h }; Start-Sleep 5 }
  Shot "max-$($x.n)"
}
foreach ($i in 1, 2) { Chord @(0x5B) 0x26; Start-Sleep 2; Edge "edge Win+Up #$i" $h; Tap 0x1B; Start-Sleep 5 }
Loom quit 1500; Stop-Process $forms
"--- log"; Get-Content ../out/err-*.txt | Select-Object -Last 120
