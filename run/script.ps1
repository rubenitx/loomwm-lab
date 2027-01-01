. ./lib.ps1
. ./mouse.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Set-Culture es-ES
$set = "$env:APPDATA\loomwm"; Remove-Item $set -Recurse -Force -ErrorAction SilentlyContinue; Remove-Item dialog.txt -ErrorAction SilentlyContinue
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-N', '5' -WorkingDirectory $PWD
Start-Process explorer C:\Windows; Start-Process notepad; Start-Sleep -Seconds 5
'=== the very first start'
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err1.txt; Start-Sleep -Seconds 4
"windows taken in while the welcome is open: $(@(& ./loomc.exe state | Where-Object { $_ -match '^[* ] w' }).Count), file $(Test-Path "$set\settings.toml")"; Save-Shot f1.png
foreach ($i in 1..3) { & $send '{ENTER}' 1100 }; Save-Shot f2.png; & $send '{ESC}' 1800
"after leaving it: $(@(& ./loomc.exe state | Where-Object { $_ -match '^[* ] w' }).Count), file $(Test-Path "$set\settings.toml")"; Save-Shot f3.png
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit $($p.ExitCode)"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err2.txt; Start-Sleep -Seconds 4; Save-Shot f4.png
Loom clock; Start-Sleep -Milliseconds 1200; Save-Shot f5.png; & $send '{ESC}' 800; Loom quit; $p.WaitForExit(6000) | Out-Null
'=== his settings'
Copy-Item his.toml "$set\settings.toml" -Force
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err3.txt; Start-Sleep -Seconds 4; & ./loomc.exe state; Save-Shot h1.png
function Chord([byte[]]$k, $ms = 900) { foreach ($x in $k) { Down $x }; for ($i = $k.Length - 1; $i -ge 0; $i--) { Up $k[$i] }; Start-Sleep -Milliseconds $ms }
'gestures'; Front; Chord 0x11,0x12,0x10,0x79; Front; Chord 0x11,0x12,0x10,0x78; Front
Down 0x11; Up 0x11; Start-Sleep -Milliseconds 60; Down 0x11; Up 0x11; Start-Sleep -Milliseconds 900; Save-Shot h2.png; Chord 0x1B
Chord 0x12,0x10,0x4F 1500; Save-Shot h3.png; Chord 0x1B
Chord 0x12,0xBF 1300; Save-Shot h4.png; foreach ($i in 1..11) { Chord 0x09 120 }; Start-Sleep -Milliseconds 700; Save-Shot h5.png; Chord 0x1B
Chord 0x12,0x10,0xBF 1300; Save-Shot h6.png; Chord 0x1B
'pause gives the keys back'; Chord 0x12,0x10,0x50; Save-Shot h7.png; Front; Chord 0x12,0x27; Front; Chord 0x12,0x10,0x50; Chord 0x12,0x27; Front
Show-Usage $p 'end'; $a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 5; $p.Refresh(); "idle 5 s: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
foreach ($i in 1..3) { "-- err$i"; Get-Content "../out/err$i.txt" | Where-Object { $_ -notmatch '^command' } | Select-Object -First 6 }
