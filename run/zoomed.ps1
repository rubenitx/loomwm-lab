# A window that starts maximised, then full width and full screen: its edges, to the pixel, at once and later.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Z -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c); [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(System.IntPtr h, int a, int[] r, int n); [DllImport("user32.dll")] public static extern bool IsZoomed(System.IntPtr h);'
$forms = Forms 'Z1,Z2,Z3'
foreach ($t in 'Z1', 'Z2') { [void][Z.U]::ShowWindow([Cert]::FindWindowW([NullString]::Value, $t), 3) }
Start-Sleep 1
Start-Loom
function Edges([string]$what) { foreach ($t in 'Z1', 'Z2', 'Z3') { $h = [Cert]::FindWindowW([NullString]::Value, $t); $r = [int[]]::new(4); [void][Z.U]::DwmGetWindowAttribute($h, 9, $r, 16); $s = (State).seats | Where-Object Title -eq $t; "{0,-34} {1} seen {2},{3} {4}x{5} want {6},{7} zoomed={8}" -f $what, $t, $r[0], $r[1], ($r[2] - $r[0]), ($r[3] - $r[1]), $s.X, $s.Y, [Z.U]::IsZoomed($h) } }
Edges 'just started'
Loom focus-first 400; Edges 'first'
foreach ($w in 1..3) {
  Loom fullscreen 250; Edges "full screen #$w"; Start-Sleep 2; Edges "full screen #$w, later"
  Loom fullscreen 250; Edges "back #$w"; Loom wide 200; Loom fullscreen 250; Edges "wide and full screen #$w"; Start-Sleep 2; Edges "wide and full screen #$w, later"; Loom fullscreen 300; Loom wide 300
  Loom focus-right 500
}
[void][Z.U]::ShowWindow([Cert]::FindWindowW([NullString]::Value, 'Z3'), 3); Start-Sleep -Milliseconds 200; Edges 'Z3 maximised by its button'; Start-Sleep 2; Edges 'later'
Loom fullscreen 250; Edges 'and full screen'; Start-Sleep 2; Edges 'later'
Loom quit 1500; Stop-Process $forms
