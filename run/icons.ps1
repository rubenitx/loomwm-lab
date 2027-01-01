# Hundreds of clicks on the icons of the islands: the window asked for always gets the keyboard.
param([int]$Times = 250, [int]$Wait = 450)
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$a = Forms 'C1,C2,C3'; $b = Forms 'D1'; $c = Forms 'E1'
Start-Loom
$r = New-Object System.Random 5; $bad = 0
foreach ($i in 1..$Times) {
  $all = @((State).press | Where-Object Tap -match '^Tap\.Window'); $p = $all[$r.Next($all.Count)]; $id = if ($p.Tap -match '0: (\d+)') { [long]$Matches[1] }
  $was = Front
  Click $p.X $p.Y; Start-Sleep -Milliseconds $Wait
  if ([Cert]::GetForegroundWindow() -ne [IntPtr]$id) {
    $bad++; $want = [Cert]::Title([IntPtr]$id); "FAIL #$i asked for $want from $was, front=$(Front) model=$(((State).seats | Where-Object Focus | Select-Object -First 1).Title)"
    Start-Sleep 1; "       a second later front=$(Front) model=$(((State).seats | Where-Object Focus | Select-Object -First 1).Title)"
    Add-Content ../out/marks.txt "#$i"
  }
  if ($r.Next(4) -eq 0) { Move-To 900 500; Start-Sleep -Milliseconds 200 }
}
"$Times clicks, $bad wrong"
Loom quit 1500; Stop-Process $a, $b, $c
"--- log"; Get-Content ../out/err-*.txt | Select-Object -Last 60
