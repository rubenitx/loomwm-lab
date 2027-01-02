# What opens with somebody else taking the keyboard at that very moment: a program that is clicked, the overview
# closing, a second click on what was chosen. Nothing of ours may be left open without hearing Esc.
param([string[]]$Exes = @('old', 'new'), [int]$Rounds = 120, [int]$Seed = 1)
. ./certify-lib.ps1
$NoLog = $true
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'D1,D2,D3,D4'
foreach ($exe in $Exes) {
  if ($exe -ne 'loomwm') { Copy-Item "$exe.exe" loomwm.exe -Force }
  Start-Loom "[look]`nappearance = `"dark`""
  $r = New-Object System.Random $Seed; $deaf = 0; $shut = 0; $fine = 0; $trail = @()
  foreach ($i in 1..$Rounds) {
    $how = $i % 4; $wait = $r.Next(0, 160)
    $x = 200 + $r.Next(0, 1500); $y = 700 + $r.Next(0, 200)
    switch ($how) {
      0 { Loomc overview | Out-Null; Start-Sleep -Milliseconds $wait; Loomc search | Out-Null }
      1 { $p = Start-Process "$Bin\loomc.exe" search -PassThru -WindowStyle Hidden; Start-Sleep -Milliseconds ($wait / 4); Click $x $y; [void]$p.WaitForExit(3000) }
      2 { Click $x $y; $p = Start-Process "$Bin\loomc.exe" search -PassThru -WindowStyle Hidden; Start-Sleep -Milliseconds ($wait / 2); Click ($x / 2) $y; [void]$p.WaitForExit(3000) }
      3 { $p = Start-Process "$Bin\loomc.exe" settings -PassThru -WindowStyle Hidden; Start-Sleep -Milliseconds ($wait / 4); [Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, "D$(1 + $i % 4)")) | Out-Null; Click $x $y; [void]$p.WaitForExit(3000) }
    }
    Start-Sleep -Milliseconds 1100
    $o = Open-Now; $f = Front
    if ($o -match '^nothing') { $shut++ } elseif ($f -match '^loomwm') { $fine++ } else { $deaf++; $trail += "round $i, way $how, $wait ms: '$o' open and '$f' has the keyboard" }
    foreach ($n in 1..3) { if ((Open-Now) -match '^nothing') { break }; Tap 0x1B; Start-Sleep -Milliseconds 500 }
    if ((Open-Now) -notmatch '^nothing') { Loomc quit | Out-Null; Start-Sleep 2; Start-Loom $null }
  }
  "$exe | $Rounds rounds: deaf $deaf, open and hearing $fine, folded $shut"
  $trail | Select-Object -First 10 | ForEach-Object { "    $_" }
  Loom quit 2000
}
