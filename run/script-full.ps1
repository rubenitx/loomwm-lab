. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
$send = { param($k, $ms = 350) [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $ms }
Set-Content wins.ps1 @'
Add-Type -AssemblyName System.Windows.Forms
$all = foreach ($n in 'Inbox','Docs','Board','Shell','Logs','Editor','Review') { $f = New-Object System.Windows.Forms.Form; $f.Text = $n; $f.Size = New-Object System.Drawing.Size 700, 500; $f.Show(); $f; Start-Sleep -Milliseconds 400 }
[System.Windows.Forms.Application]::Run()
'@
$set = "$env:APPDATA\loomwm"
New-Item -ItemType Directory -Force $set | Out-Null
$names = "[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Term`"`n[[workspace]]`nnumber = 3`nname = `"Comms`"`n[[workspace]]`nnumber = 5`nname = `"Cursor`"`n"
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1

"== first start, Spanish keyboard, no file: skip the welcome"
Set-Culture es-ES
Set-WinUserLanguageList es-ES -Force
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Remove-Item "$set\settings.toml", "$env:LOCALAPPDATA\loomwm" -Recurse -Force -ErrorAction SilentlyContinue
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError "../out/err-first.txt"
Start-Sleep -Seconds 5; Save-Shot "first-welcome.png"; & $send '{ESC}' 1200
"file after skipping: $(Test-Path "$set\settings.toml")"
Get-Content "$set\settings.toml" -Encoding UTF8 -TotalCount 2
Loom quit; $p.WaitForExit(5000) | Out-Null
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError "../out/err-second.txt"
Start-Sleep -Seconds 5; Save-Shot "first-again.png"; Loom quit; $p.WaitForExit(5000) | Out-Null

foreach ($cfg in @(@(1920,1080,100,'a'), @(1920,1080,200,'b'), @(1280,720,150,'c'))) {
  $w, $h, $pc, $tag = $cfg
  Set-DisplayResolution -Width $w -Height $h -Force 2>&1 | Out-Null
  [Dpi]::Scale('\\.\DISPLAY1', $pc); Start-Sleep -Seconds 3
  $k = $pc / 100.0
  foreach ($lang in 'es', 'en') {
    $t = "$tag-$lang"; "======== $t"
    if ($lang -eq 'es') { Set-Culture es-ES; Set-WinUserLanguageList es-ES -Force; $look = 'dark' } else { Set-Culture en-US; Set-WinUserLanguageList en-US -Force; $look = 'light' }
    Set-Content "$set\settings.toml" "[look]`nappearance = `"$look`"`n$names" -Encoding ascii
    Remove-Item "$env:LOCALAPPDATA\loomwm\desk.txt" -ErrorAction SilentlyContinue
    $wins = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', 'wins.ps1' -PassThru -WorkingDirectory $PWD
    Start-Sleep -Seconds 5
    $p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError "../out/err-$t.txt"
    Start-Sleep -Seconds 4
    Loom focus-last; Start-Sleep -Milliseconds 500; Loom move-to-workspace-5; Start-Sleep -Milliseconds 800
    Loom workspace-1; Start-Sleep -Milliseconds 500; Loom focus-last; Start-Sleep -Milliseconds 400; Loom move-to-workspace-2; Start-Sleep -Milliseconds 800
    Loom workspace-3; Start-Sleep -Milliseconds 500; Loom workspace-1; Start-Sleep -Milliseconds 500; Loom focus-first; Start-Sleep -Milliseconds 1500
    Save-Shot "$t-01-rest.png"
    Loom overview; Start-Sleep -Milliseconds 1800; Save-Shot "$t-02-overview5.png"; Loom overview; Start-Sleep -Milliseconds 900
    if ($lang -eq 'es') {
      Loom focus-last; Start-Sleep -Milliseconds 400; Loom move-to-workspace-6; Start-Sleep -Milliseconds 700; Loom workspace-1; Start-Sleep -Milliseconds 500
      Loom focus-last; Start-Sleep -Milliseconds 400; Loom move-to-workspace-7; Start-Sleep -Milliseconds 700; Loom workspace-1; Start-Sleep -Milliseconds 700
      Loom overview; Start-Sleep -Milliseconds 1800; Save-Shot "$t-03-overview7.png"
      & $send '{DOWN}' 900; & $send '{DOWN}' 900; & $send '{DOWN}' 1200; Save-Shot "$t-04-overview7-mid.png"; Loom overview; Start-Sleep -Milliseconds 900
      Loom workspace-1; Start-Sleep -Milliseconds 700
    }
    Loom settings; Start-Sleep -Milliseconds 1800
    foreach ($i in 1..7) {
      Save-Shot "$t-1$i-page.png"
      if ($i -eq 4) { Move-To ([int](300 * $k)) ([int](($h / $k - 120) * $k)); Start-Sleep -Milliseconds 1200; Save-Shot "$t-18-try.png"; Move-To ($w - 5) ($h - 60) }
      if ($tag -ne 'a' -or $i -eq 4) { & $send '{PGDN}' 900; Save-Shot "$t-2$i-down.png"; & $send '{PGDN}' 200; & $send '{PGDN}' 200; & $send '{PGDN}' 200; & $send '{PGDN}' 200; & $send '{PGDN}' 900; if ($i -eq 4) { Save-Shot "$t-29-end.png" } }
      & $send '{RIGHT}' 1000
    }
    # the ring: on the first page, a tab, the slider and a choice
    foreach ($i in 1..3) { & $send '{TAB}' 300 }; Start-Sleep -Milliseconds 600; Save-Shot "$t-30-ring-tab.png"
    foreach ($i in 1..7) { & $send '{TAB}' 250 }; & $send '{RIGHT}' 900; Save-Shot "$t-31-ring-control.png"
    & $send '{TAB}' 300; & $send '{TAB}' 900; Save-Shot "$t-32-ring-choice.png"
    & $send '+{TAB}' 200; & $send '+{TAB}' 900
    & $send '{ESC}' 900
    Loom settings; Start-Sleep -Milliseconds 1500
    foreach ($i in 1..3) { & $send '{RIGHT}' 500 }
    foreach ($i in 1..30) { & $send '{TAB}' 120 }; Start-Sleep -Milliseconds 1200; Save-Shot "$t-33-ring-shortcut.png"
    & $send '{ENTER}' 900; Save-Shot "$t-34-recording.png"; & $send '%{LEFT}' 1200; Save-Shot "$t-35-lost.png"
    Start-Sleep -Seconds 4
    Set-Content "$set\settings.toml" "[look`n$names" -Encoding ascii; Start-Sleep -Milliseconds 1200; Save-Shot "$t-36-broken.png"
    Set-Content "$set\settings.toml" "[look]`nappearance = `"$look`"`n$names" -Encoding ascii; Start-Sleep -Milliseconds 1200
    & $send '{ESC}' 900
    Loom welcome; Start-Sleep -Milliseconds 2500
    foreach ($i in 1..7) { Save-Shot "$t-4$i-welcome.png"; if ($i -eq 6) { foreach ($j in 1..3) { & $send '{TAB}' 250 }; Start-Sleep -Milliseconds 700; Save-Shot "$t-48-welcome-ring.png"; & $send '{ESC}' 700; break }; & $send '{ENTER}' 1100 }
    Loom welcome; Start-Sleep -Milliseconds 1800; foreach ($i in 1..6) { & $send '{ENTER}' 500 }; Start-Sleep -Milliseconds 900; Save-Shot "$t-47-welcome.png"; & $send '{ESC}' 900
    Move-To ([int]($w - 70 * $k)) ([int](26 * $k)); Start-Sleep -Milliseconds 300; Press; Release; Start-Sleep -Milliseconds 2000; Save-Shot "$t-50-status.png"
    foreach ($i in 1..5) { & $send '{TAB}' 300 }; Start-Sleep -Milliseconds 600; Save-Shot "$t-51-status-ring.png"; & $send '{ESC}' 700
    Loom search; Start-Sleep -Milliseconds 900; & $send 'set' 900; Save-Shot "$t-52-search.png"; & $send '{ESC}' 700
    Loom quit; $p.WaitForExit(5000) | Out-Null; "$t exit: $($p.ExitCode)"
    Stop-Process -Id $wins.Id -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 1
  }
}
Set-WinUserLanguageList en-US -Force
[Dpi]::Scale('\\.\DISPLAY1', 100)
