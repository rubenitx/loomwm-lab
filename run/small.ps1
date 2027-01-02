# The logo where it is small: the head of the settings and About at 100 and 150 %, dark and light, the welcome at rest,
# and what the program weighs with the halves of its pictures.
. ./certify-lib.ps1
. ./scale.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
function About-Shot($name) {
  Loom settings 2500; Shot "settings-$name"
  $p = (State).press | Where-Object { $_.Tap -match 'About' } | Select-Object -First 1
  if ($p) { Click $p.X $p.Y; Move-To 5 600; Start-Sleep -Seconds 3; Shot "about-$name" } else { "no About to press at $name" }
}
foreach ($percent in 100, 150) {
  [Dpi]::Scale('\\.\DISPLAY1', $percent); Start-Sleep -Seconds 3
  foreach ($theme in 'dark', 'light') {
    Start-Loom "[look]`nappearance = `"$theme`""
    Loom welcome 4000; Shot "welcome-$theme-$percent"
    About-Shot "$theme-$percent"
    Loom quit 1500
  }
}
[Dpi]::Scale('\\.\DISPLAY1', 100); Start-Sleep -Seconds 3
foreach ($exe in 'old', 'loomwm', 'old', 'loomwm') {
  if ($exe -eq 'old') { Copy-Item loomwm.exe new.exe -Force; Copy-Item old.exe loomwm.exe -Force }
  Start-Loom "[look]`nappearance = `"dark`""
  Loom welcome 5000
  $p = Get-Process -Id (Running)[0].ProcessId
  "$exe welcome: private={0:n1} MB ws={1:n1} MB" -f ($p.PrivateMemorySize64/1MB), ($p.WorkingSet64/1MB)
  $a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 5; $p.Refresh()
  "$exe cpu in 5 s of the welcome at rest: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
  Loom quit 1500
  if ($exe -eq 'old') { Copy-Item new.exe loomwm.exe -Force }
}
