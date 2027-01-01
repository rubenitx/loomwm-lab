# Why the edge of a window does not take a colour: whether it is refused, undone by its program, or not drawn at all.
param([string]$Url = '')
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Z -Name U -MemberDefinition @"
[DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(System.IntPtr h, int a, int[] r, int n);
[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(System.IntPtr h, int a, ref uint v, int n);
[DllImport("user32.dll")] public static extern System.IntPtr GetWindowLongPtrW(System.IntPtr h, int i);
[DllImport("user32.dll")] public static extern bool GetLayeredWindowAttributes(System.IntPtr h, out uint k, out byte a, out uint f);
[DllImport("user32.dll")] public static extern bool MoveWindow(System.IntPtr h, int x, int y, int w, int he, bool r);
[DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr h, System.IntPtr a, int x, int y, int w, int he, uint f);
"@
$f = "$env:TEMP\wave.zip"; curl.exe -sL $Url -o $f; New-Item -ItemType Directory -Force C:\wave | Out-Null; tar.exe -xf $f -C C:\wave
$exe = (Get-ChildItem C:\wave -Recurse -Filter Wave.exe | Select-Object -First 1).FullName
"wave $((Get-Item $exe).VersionInfo.ProductVersion) chromium/electron: $((Select-String -Path $exe -Pattern 'Electron/[\d.]+' -Encoding ascii -List | ForEach-Object { $_.Matches[0].Value }))"
Start-Process $exe; Start-Sleep 20
$forms = Forms 'C1'
$wave = (Get-Process Wave | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1).MainWindowHandle
$c1 = [Cert]::FindWindowW([NullString]::Value, 'C1')
function Seen($h) { $r = [int[]]::new(4); [void][Z.U]::DwmGetWindowAttribute($h, 9, $r, 16); $r }
function Px($h) {
  $r = Seen $h; $y = [int](($r[1] + $r[3]) / 2); $b = New-Object System.Drawing.Bitmap 5, 1; $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen($r[0] - 2, $y, 0, 0, $b.Size); (0..4 | ForEach-Object { '{0:x6}' -f ($b.GetPixel($_, 0).ToArgb() -band 0xFFFFFF) }) -join ' '
}
function Paint($h, [uint32]$color) { $c = $color; [Z.U]::DwmSetWindowAttribute($h, 34, [ref]$c, 4) }
foreach ($x in @{ n = 'C1'; h = $c1 }, @{ n = 'Wave'; h = $wave }) {
  $h = $x.h; [void][Z.U]::MoveWindow($h, 300, 200, 900, 600, $true); Start-Sleep 1
  $t = [int[]]::new(1); $e = [Z.U]::DwmGetWindowAttribute($h, 37, $t, 4); $p = [int[]]::new(1); $e2 = [Z.U]::DwmGetWindowAttribute($h, 33, $p, 4)
  "== $($x.n) class $([Cert]::Class($h)) style {0:x8} ex {1:x8} border thickness $($t[0]) ({2:x8}) corners $($p[0]) ({3:x8})" -f [Z.U]::GetWindowLongPtrW($h, -16).ToInt64(), [Z.U]::GetWindowLongPtrW($h, -20).ToInt64(), $e, $e2
  [void][Cert]::SetForegroundWindow($h); Start-Sleep 2
  "  as it is            $(Px $h)"
  "  painted green: {0:x8}" -f (Paint $h 0x0000FF00)
  foreach ($ms in 60, 300, 1000, 2500) { Start-Sleep -Milliseconds $ms; "  +$ms  $(Px $h)" }
  [void][Cert]::SetForegroundWindow($c1); Start-Sleep -Milliseconds 700; if ($x.n -eq 'C1') { [void][Cert]::SetForegroundWindow($wave); Start-Sleep -Milliseconds 700 }
  "  out of the foreground  $(Px $h)"
  [void][Cert]::SetForegroundWindow($h); foreach ($ms in 60, 300, 1000) { Start-Sleep -Milliseconds $ms; "  in front again +$ms  $(Px $h)" }
  "  painted again: {0:x8}" -f (Paint $h 0x0000FF00); foreach ($ms in 60, 300, 1000) { Start-Sleep -Milliseconds $ms; "  +$ms  $(Px $h)" }
  Shot "edge-$($x.n)"
}
Stop-Process $forms; Get-Process Wave | Stop-Process -Force
