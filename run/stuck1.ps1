. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
Loom search 900; "opened $(Open-Now) $(Front)"
$extra = Forms 'Doomed'; Start-Sleep 1; "appeared $(Open-Now) $(Front)"
Loom quit 1500; Stop-Process $forms, $extra
Get-Content "$Out\err-*.txt"
