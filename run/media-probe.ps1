# Proof before anything else: what a desktop program without a package hears of what Edge plays.
. ./certify-lib.ps1
. ./media-page.ps1
Get-CimInstance Win32_SoundDevice | ForEach-Object { "sound device: $($_.Name)" }
Play-Page
Shot 'probe-edge'
$p = Start-Process "$Bin\probe.exe" -RedirectStandardError "$Out\probe.txt" -PassThru
$null = $p.WaitForExit(60000)
Get-Content "$Out\probe.txt"
