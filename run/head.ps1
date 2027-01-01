. ./stagehands.ps1
. ./scale.ps1
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
$names = "`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Term`"`n[[workspace]]`nnumber = 3`nname = `"Comms`""
Set-Culture es-ES
Settings "[look]`nappearance = `"dark`"$names"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
function Away { Move-To 960 700; Start-Sleep -Milliseconds 400 }
function Point($x, $y, $name) { Move-To $x $y; Start-Sleep -Milliseconds 900; Save-Shot $name }
