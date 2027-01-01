. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
. ./prog.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
& "$env:JAVA_HOME_8_X64\bin\javac.exe" -d . Sw.java
function Tell($c) { Set-Content sw.cmd $c; Start-Sleep -Milliseconds 300 }
Start-Wm
$a = Arrive 'javaw' { Start-Process "$env:JAVA_HOME_17_X64\bin\javaw.exe" -ArgumentList '-cp', '.', 'Sw', 'sw.cmd' } 'Swing - Main'
$h = $a.H
Start-Sleep 5; Tell 'move'; Start-Sleep 2; "after move: $([Px]::Get([IntPtr]$h).At)"; & ./loomc.exe state
Tell 'ownerless'; Start-Sleep 3; & ./loomc.exe state; Tell 'close'; Start-Sleep 2
Tell 'max'; Start-Sleep 3; "after max: $([Px]::Get([IntPtr]$h).At)"; Tell 'normal'; Start-Sleep 2
Tell 'tooltip'; Start-Sleep 2; Wins javaw | % { Show-Win $_ }; $xy = (Get-Content sw.pos) -split ' '; Glide 300 700 ([int]$xy[0] + 20) ([int]$xy[1] + 10); Start-Sleep 2; Wins javaw | % { Show-Win $_ }; Save-Shot tip.png
Move-To 5 500; Tell 'move'; Start-Sleep 2; "after move 2: $([Px]::Get([IntPtr]$h).At)"; & ./loomc.exe state
Loom focus-left; Start-Sleep 1; Loom focus-right; Start-Sleep 1; "after focus: $([Px]::Get([IntPtr]$h).At)"
Get-Process javaw | Stop-Process -Force
Stop-Wm; Get-Content ../out/err-100.txt
