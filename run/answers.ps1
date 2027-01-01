# The search that answers and the timer, on a real desktop, as a person would. Needs the probe build and
# lib.ps1 beside it as certify-lib.ps1. Nothing here shuts down, restarts or signs out: those stop at the question.
. ./certify-lib.ps1
$script:bad = 0; $script:good = 0
function Check([string]$What, [bool]$Ok, $Seen = '') { if ($Ok) { $script:good++; "ok    $What" } else { $script:bad++; "FAIL  $What   [$Seen]" } }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Say([string]$t) { [System.Windows.Forms.SendKeys]::SendWait([regex]::Replace($t, '[+^%~(){}\[\]]', '{$0}')); Start-Sleep -Milliseconds 700 }
function Ask([string]$t) { if ((Open-Now) -match '^search') { Tap 0x1B; Start-Sleep -Milliseconds 500 }; Loom search 600; Say $t }
function Rows { @((State).found | ForEach-Object { "$($_.Hit) :: $($_.Title) :: $($_.Detail)" }) }
function First { @((State).found)[0] }
function Timer-File { "$(Get-Content "$env:LOCALAPPDATA\loomwm\timer.txt" -Raw -ErrorAction SilentlyContinue)".Trim() }
function Cpu-Ms { (Get-Process -Id (Running).ProcessId).TotalProcessorTime.TotalMilliseconds }
function Memory-Kb { [int]((Get-Process -Id (Running).ProcessId).PrivateMemorySize64 / 1024) }
function Presses([string]$Match) { @((State).press | Where-Object Tap -match $Match) }
function Press-Tap([string]$Match) { $p = (Presses $Match)[0]; if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900; $true } else { $false } }

foreach ($culture in 'es-ES', 'en-US') {
  Set-Culture $culture
  $en = $culture -eq 'en-US'; $tag = if ($en) { 'en' } else { 'es' }
  "=== $culture"
  $forms = Forms 'github.com - Notas de la casa,Bloqueador de pruebas'
  Set-Content "$env:LOCALAPPDATA\loomwm\timer.txt" '' -ErrorAction SilentlyContinue
  Start-Loom $(if ($en) { "[look]`nappearance = `"dark`"" } else { '[look]' })
  $asks = if ($en) { '20% of 350', '5 km to miles', '72 f', 'timer 5 pasta', 'shut down', 'bin' } else { '20% de 350', '350 + 21%', '1/0', '123456789*987654321', '5 km en millas', '72 f', '180 cm a pies', '3 h en min', '2 GB a MB', '10 min', 'temporizador 25', '1 h 30', 'timer 5 pasta', 'github.com', 'C:\Windows', 'bloquear', 'suspender', 'wifi', 'papelera', 'recortar', 'zzzz' }
  $n = 0
  foreach ($a in $asks) {
    $n++; Ask $a; "--- $a"; Rows | Select-Object -First 4
    Shot "$tag-$n"
  }
  Tap 0x1B; Start-Sleep -Milliseconds 500
  if (-not $en) {
    # Copying.
    Ask '2+3*4'; Check 'a sum is the first row' ((First).Hit -eq 'Hit.Reply' -and (First).Title -eq '14') (Rows)
    Set-Clipboard 'nothing'; Tap 0x0D; Start-Sleep -Milliseconds 300; Shot 'copied'
    Check 'Enter copies and closes' ((Get-Clipboard) -eq '14' -and (Open-Now) -match '^nothing') "$(Get-Clipboard) $(Open-Now)"
    Ask '1000*1000,5'; [void](Press-Tap '^Tap\.Found \{ 0: 0 \}')
    Check 'a click copies, without thousands spaces' ((Get-Clipboard) -eq '1000500') (Get-Clipboard)
    # Those that lose something ask first. Never a second Enter on these three.
    foreach ($word in 'apagar', 'reiniciar', 'cerrar sesion') {
      Ask $word; "--- $word"; Rows | Select-Object -First 2; Tap 0x0D; Start-Sleep -Milliseconds 900; Shot "ask-$($word.Split(' ')[0])"
      Check "$word asks and stays" ((Open-Now) -match '^search') (Open-Now)
      Say 'x'; Tap 0x08; Start-Sleep -Milliseconds 400; Tap 0x1B; Start-Sleep -Milliseconds 500
    }
    # The bin: a file in it; a held Enter must not confirm, a second press does.
    Set-Content "$env:TEMP\for-the-bin.txt" 'x'
    Add-Type -AssemblyName Microsoft.VisualBasic
    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile("$env:TEMP\for-the-bin.txt", 'OnlyErrorDialogs', 'SendToRecycleBin')
    function In-Bin { @((New-Object -ComObject Shell.Application).NameSpace(10).Items()).Count }
    $had = In-Bin
    Ask 'vaciar'; Down 0x0D; Start-Sleep -Milliseconds 200; Down 0x0D; Start-Sleep -Milliseconds 100; Down 0x0D; Up 0x0D; Start-Sleep -Milliseconds 900; Shot 'ask-vaciar'
    Check 'a held Enter only asks' ((Open-Now) -match '^search' -and (In-Bin) -eq $had) "$(Open-Now) $(In-Bin)/$had"
    Tap 0x0D; Start-Sleep -Seconds 3
    Check 'the second Enter empties the bin' ($had -gt 0 -and (In-Bin) -eq 0 -and (Open-Now) -match '^nothing') "$(In-Bin)/$had $(Open-Now)"
    # The second click of a double one is no yes.
    Set-Content "$env:TEMP\for-the-bin.txt" 'x'
    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile("$env:TEMP\for-the-bin.txt", 'OnlyErrorDialogs', 'SendToRecycleBin')
    Ask 'vaciar'; $p = (Presses '^Tap\.Found \{ 0: 0 \}')[0]; Click $p.X $p.Y; Button 2; Button 4; Start-Sleep -Seconds 2
    Check 'a double click only asks' ((Open-Now) -match '^search' -and (In-Bin) -eq 1) "$(Open-Now) $(In-Bin)"
    Tap 0x1B; Start-Sleep -Milliseconds 500
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    foreach ($p in @(@('oscuro', 0), @('claro', 1))) {
      Ask "windows en $($p[0])"; Tap 0x0D; Start-Sleep -Seconds 2; Shot "windows-$($p[0])"
      Check "Windows in $($p[0])" ((Get-ItemProperty $key).AppsUseLightTheme -eq $p[1]) (Get-ItemProperty $key).AppsUseLightTheme
      # Our islands follow the system: a look at the timer card and the search in both.
      Ask '5 km'; Shot "search-$($p[0])"; Tap 0x1B; Start-Sleep -Milliseconds 500
    }
  }
  # The timer.
  $word = if ($en) { 'timer 10 min pasta' } else { 'temporizador 10 min pasta' }
  Ask $word; Tap 0x0D; Start-Sleep -Milliseconds 1200; Shot "$tag-timer-island"
  Check "$tag the timer is kept" ((Timer-File) -match '^\d+ 600000 0 pasta$') (Timer-File)
  Loom clock 1200; Shot "$tag-timer-card"
  Check "$tag the card has three buttons" ((Presses '^Tap\.Timer').Count -eq 3) (Presses 'Timer' | ForEach-Object Tap)
  [void](Press-Tap 'TimerDo\.More'); Check "$tag a minute more" ((Timer-File) -match '^\d+ 660000 0 ') (Timer-File)
  [void](Press-Tap 'TimerDo\.Pause'); Shot "$tag-timer-paused"; Check "$tag paused" ((Timer-File) -match ' 660000 [1-9]\d+ pasta') (Timer-File)
  Tap 0x1B; Start-Sleep -Seconds 2; $c = Cpu-Ms; Start-Sleep -Seconds 20; "processor with a paused timer: $([int]((Cpu-Ms) - $c)) ms in 20 s"
  Loom clock 900; [void](Press-Tap 'TimerDo\.Pause'); Check "$tag goes on" ((Timer-File) -match ' 660000 0 pasta') (Timer-File)
  $stop = @((State).tab | Where-Object Tap -match 'TimerDo\.Stop')[0]
  if ($stop) { foreach ($i in 0..$stop.I) { Tap 0x09 }; Start-Sleep -Milliseconds 500; Shot "$tag-timer-ring-on-stop"; Tap 0x0D; Start-Sleep -Milliseconds 900 }
  Check "$tag Tab and Enter stop it" ((Timer-File) -eq '' -and (Presses '^Tap\.Timer').Count -eq 0) (Timer-File)
  Shot "$tag-card-gone"; Tap 0x1B; Start-Sleep -Seconds 2
  $c = Cpu-Ms; Start-Sleep -Seconds 20; "processor without a timer: $([int]((Cpu-Ms) - $c)) ms in 20 s"
  # Starting again.
  Ask 'timer 3 min'; Tap 0x0D; Start-Sleep -Seconds 2; $before = Timer-File
  $c = Cpu-Ms; Start-Sleep -Seconds 20; "processor with a running timer: $([int]((Cpu-Ms) - $c)) ms in 20 s"
  Loom quit 1500; Start-Loom $null; Shot "$tag-timer-after-start"
  Check "$tag it goes on after starting again" ($before -ne '' -and (Timer-File) -eq $before) "$(Timer-File) / $before"
  # The end.
  $word = if ($en) { 'timer 14 s tea' } else { 'temporizador 14 s té verde' }
  Ask $word; Tap 0x0D; Start-Sleep -Milliseconds 5500; Shot "$tag-last-seconds"
  $w = [Diagnostics.Stopwatch]::StartNew(); while (-not (Presses '^Tap\.Silence').Count -and $w.ElapsedMilliseconds -lt 15000) { Start-Sleep -Milliseconds 100 }
  Start-Sleep -Milliseconds 200; Shot "$tag-time-up-1"; Start-Sleep -Milliseconds 420; Shot "$tag-time-up-2"; Start-Sleep -Seconds 6; Shot "$tag-time-up-still"
  Check "$tag it rings and is no longer kept" ((Presses '^Tap\.Silence').Count -gt 0 -and (Timer-File) -eq '') (Timer-File)
  # Over a search too, where there is room for both.
  [void](Press-Tap '^Tap\.Silence'); Check "$tag a press folds it" ((Presses '^Tap\.Silence').Count -eq 0); Shot "$tag-folded"
  if (-not $en) {
    Ask 'temporizador 2 s'; Tap 0x0D; Start-Sleep -Seconds 4; $there = (Presses '^Tap\.Silence').Count; Start-Sleep -Seconds 30
    Check 'it folds after half a minute' ($there -gt 0 -and (Presses '^Tap\.Silence').Count -eq 0) $there
    Loom search 400; Tap 0x1B; Start-Sleep 1; $m = Memory-Kb
    foreach ($i in 1..200) { Loom search 60; [System.Windows.Forms.SendKeys]::SendWait('5 km'); Start-Sleep -Milliseconds 60; Tap 0x1B 10; Start-Sleep -Milliseconds 40 }
    Start-Sleep 3; "memory after 200 searches: $m -> $(Memory-Kb) KB"
    $m = Memory-Kb
    foreach ($i in 1..200) { Loom search 60; [System.Windows.Forms.SendKeys]::SendWait('timer 30 s'); Start-Sleep -Milliseconds 80; Tap 0x0D 10; Start-Sleep -Milliseconds 60 }
    # One rings over a narrow screen's search only once it folds.
    Start-Sleep 40; "memory after 200 timers: $m -> $(Memory-Kb) KB"
    # A low screen.
    Set-DisplayResolution -Width 1024 -Height 768 -Force 2>&1 | Out-Null; Start-Sleep 3
    Ask 'timer 5 una etiqueta bastante larga para la isla'; Shot 'low-search'; Tap 0x0D; Start-Sleep 1; Shot 'low-island'; Loom clock 1200; Shot 'low-card'; Tap 0x1B; Start-Sleep 1
    Ask 'e'; Shot 'low-many'; Tap 0x1B; Start-Sleep 1
    Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null; Start-Sleep 3
    # What opens something else, at the end.
    Ask 'github.com'; Tap 0x0D; Start-Sleep 6; Shot 'opened-address'
    Ask 'como hacer pan & mas'; Check 'with nothing else the web is chosen' ((First).Hit -eq 'Hit.Web') (Rows); Tap 0x0D; Start-Sleep 6; Shot 'opened-web'
    @(Get-CimInstance Win32_Process -Filter "Name='msedge.exe'" | Where-Object CommandLine -match 'github|google\.com/search' | Select-Object -First 3 | ForEach-Object { $_.CommandLine -replace '^.*msedge\.exe"? ', 'edge: ' })
    Ask 'wifi'; Tap 0x0D; Start-Sleep 4; Shot 'opened-wifi'; "front after wifi: $(Front)"
  }
  Loom quit 1500; Stop-Process $forms -ErrorAction SilentlyContinue
  Get-Process msedge, SystemSettings -ErrorAction SilentlyContinue | Stop-Process -Force
}
# Locking, last of all: nothing can be looked at afterwards.
Set-Culture es-ES; Start-Loom; Ask 'bloquear'; Tap 0x0D; Start-Sleep -Seconds 4
Check 'Lock locks' (@(Get-Process LogonUI -ErrorAction SilentlyContinue).Count -gt 0) "front=$(Front)"
"answers: $($script:good) ok, $($script:bad) failed"
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String 'trap|panic|abort|assert' | Select-Object -First 5 }
