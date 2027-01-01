. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
foreach ($i in 1..4) {
  Loom search 900; "opened $(Open-Now) $(Front)"
  $extra = Forms 'Doomed'; Start-Sleep 1; "appeared $(Open-Now) $(Front)"
  Stop-Process $extra; Start-Sleep 1
  if ((Open-Now) -ne 'nothing') { Loom search 900 }
}
Loom quit 1500; Stop-Process $forms
Get-Content "$Out\err-*.txt"
