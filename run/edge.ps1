# The line of light around the window in hand, in programs that draw a border of their own: what colour its edge is.
param([string]$Url = '')
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Z -Name U -MemberDefinition '[DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(System.IntPtr h, int a, int[] r, int n);'
if ($Url) {
  $f = "$env:TEMP\wave.zip"; curl.exe -sL $Url -o $f; New-Item -ItemType Directory -Force C:\wave | Out-Null; tar.exe -xf $f -C C:\wave
  $exe = (Get-ChildItem C:\wave -Recurse -Filter Wave.exe | Select-Object -First 1).FullName
  "wave: $exe $((Get-Item $exe).VersionInfo.ProductVersion) electron $((Get-ChildItem (Split-Path $exe) -Filter version -ErrorAction SilentlyContinue | Get-Content))"
  Start-Process $exe; Start-Sleep 20
}
$forms = Forms 'C1,C2'; Start-Process notepad; Start-Sleep 2
Start-Loom "[look]`nappearance = `"dark`""
function Edge-Of([string]$what) {
  $h = [Cert]::GetForegroundWindow(); $r = [int[]]::new(4); [void][Z.U]::DwmGetWindowAttribute($h, 9, $r, 16)
  $b = New-Object System.Drawing.Bitmap 5, 1; $g = [System.Drawing.Graphics]::FromImage($b)
  $y = [int](($r[1] + $r[3]) / 2)
  $g.CopyFromScreen($r[0] - 2, $y, 0, 0, $b.Size); $left = (0..4 | ForEach-Object { '{0:x6}' -f ($b.GetPixel($_, 0).ToArgb() -band 0xFFFFFF) }) -join ' '
  $g.CopyFromScreen($r[2] - 3, $y, 0, 0, $b.Size); $right = (0..4 | ForEach-Object { '{0:x6}' -f ($b.GetPixel($_, 0).ToArgb() -band 0xFFFFFF) }) -join ' '
  "{0,-10} {1,-26} left {2} | right {3}" -f $what, ([Cert]::Title($h) -replace '^(.{24}).*', '$1'), $left, $right
}
& "$Bin\loomc.exe" state | Select-String 'Kind'
Loom focus-first 1500
foreach ($round in 1..2) { foreach ($i in 1..4) { foreach ($ms in 40, 60, 100, 200, 900) { Start-Sleep -Milliseconds $ms; Edge-Of "+$ms" }; Shot "edge-$round-$i"; Loomc focus-right | Out-Null }; Loom focus-first 1200 }
# Coming back to it with a click, as its program sees it.
foreach ($s in (State).seats | Where-Object Kind -eq 'Tiled') { $x = [int]($s.X + $s.W / 2); if ($x -gt 0 -and $x -lt 1920) { Click $x 300; Start-Sleep -Milliseconds 1200; Edge-Of 'click' } }
Loom quit 1500; Stop-Process $forms; Get-Process Wave, notepad -ErrorAction SilentlyContinue | Stop-Process -Force
