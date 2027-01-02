. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Z -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c); [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(System.IntPtr h, int a, int[] r, int n); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h);'
$forms = Forms 'Z1,Z2,Z3'
Start-Loom
function Edge([string]$what, $t) { $h = [Cert]::FindWindowW([NullString]::Value, $t); $r = [int[]]::new(4); [void][Z.U]::DwmGetWindowAttribute($h, 9, $r, 16); $s = (State).seats | Where-Object Title -eq $t; "{0,-44} {1} seen {2},{3} {4}x{5} want {6},{7} {8}x{9} zoomed={10}" -f $what, $t, $r[0], $r[1], ($r[2] - $r[0]), ($r[3] - $r[1]), $s.X, $s.Y, $s.W, $s.H, [Z.U]::IsZoomed($h) }
function Maximise($what, $t) { [void][Z.U]::ShowWindow([Cert]::FindWindowW([NullString]::Value, $t), 3); foreach ($ms in 200, 800, 1500) { Start-Sleep -Milliseconds $ms; Edge "$what, +$ms" $t } }
foreach ($t in 'Z3', 'Z1') {
  Loom $(if ($t -eq 'Z3') { 'focus-last' } else { 'focus-first' }) 900
  Maximise 'straight' $t; Loom wide 900; Edge 'wide off' $t
  Loom fullscreen 500; Loom fullscreen 500; Maximise 'after full screen and back' $t; Loom wide 900; Edge 'wide off' $t
  Loom wide 400; Loom wide 400; Maximise 'after wide and back' $t; Loom wide 900; Edge 'wide off' $t
  Loom wide 200; Loom fullscreen 250; Start-Sleep 2; Loom fullscreen 300; Loom wide 300; Loom focus-right 500; Maximise 'after all of it' $t; Loom wide 900; Edge 'wide off' $t
}
Loom quit 1500; Stop-Process $forms
"--- log"; Get-Content ../out/err-*.txt
