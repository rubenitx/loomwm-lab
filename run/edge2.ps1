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
function Say([string]$what, $h) { Start-Sleep -Milliseconds 250; "  {0,-44} {1}" -f $what, (Px $h) }
$h = $wave
[void][Cert]::SetForegroundWindow($h); Start-Sleep 1
[void](Paint $h 0x0000FF00); Say 'painted' $h
[void][Z.U]::SetWindowPos($h, [IntPtr]::Zero, 200, 150, 0, 0, 0x15); Say 'moved' $h
[void](Paint $h 0x0000FF00); [void][Z.U]::SetWindowPos($h, [IntPtr]::Zero, 0, 0, 1000, 700, 0x16); Say 'resized' $h
[void](Paint $h 0x0000FF00); [void][Z.U]::SetWindowPos($h, [IntPtr]::Zero, 100, 2000, 900, 700, 0x14); Start-Sleep -Milliseconds 300; [void][Z.U]::SetWindowPos($h, [IntPtr]::Zero, 100, 100, 900, 700, 0x14); Say 'out of the screen and back' $h
[void][Z.U]::SetWindowPos($h, [IntPtr]::Zero, 100, 2000, 900, 700, 0x14); Start-Sleep -Milliseconds 300; [void](Paint $h 0x0000FF00); [void][Z.U]::SetWindowPos($h, [IntPtr]::Zero, 100, 100, 900, 700, 0x14); Say 'painted while out, then back' $h
[void](Paint $h 0x0000FF00); [void][Cert]::ShowWindow($h, 6); Start-Sleep 1; [void][Cert]::ShowWindow($h, 9); Say 'minimised and back' $h
"== with loomwm"
Start-Loom "[look]`nappearance = `"dark`""
& "$Bin\loomc.exe" state | Select-String 'Kind'
foreach ($i in 1..3) {
  Loom focus-first 1200; $f = [Cert]::GetForegroundWindow(); "  front $([Cert]::Title($f))"; Say "focus-first #$i" $f
  Loom focus-right 1200; $f = [Cert]::GetForegroundWindow(); "  front $([Cert]::Title($f))"; Say "focus-right #$i" $f
}
Say 'Wave now' $wave; [void](Paint $wave 0x0000FF00); Say 'Wave painted by hand' $wave
Loom focus-first 1200; Loom focus-right 1200; Loom focus-first 1200; Say 'Wave after going and coming' $wave; Say 'C1' $c1
Shot 'edge-loom'
Loom quit 1500; Stop-Process $forms; Get-Process Wave | Stop-Process -Force
"--- log"; Get-Content ../out/err-*.txt | Select-Object -Last 40
