. ./lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
./e2e.ps1 -Bin . -Out ../out
"exit $LASTEXITCODE"
