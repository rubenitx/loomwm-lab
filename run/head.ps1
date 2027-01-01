. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
. ./prog.ps1
. ./tools.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
