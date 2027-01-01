# N5: glass, the size of the islands, hiding them, the clock and the processor, and their page.
param([string]$Part = 'glass')
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
if ($Part -eq 'glass') {
  Start-Process "$Bin\glass.exe" -RedirectStandardError "$Out\glass.txt" -WorkingDirectory $Bin
  Start-Sleep -Seconds 5; Shot glass; Start-Sleep -Seconds 17
  Get-Content "$Out\glass.txt"
}
