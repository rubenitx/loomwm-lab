& ./e2e.ps1 -Bin . -Out ../out
"e2e exit: $LASTEXITCODE"
Get-Process loomwm -ErrorAction SilentlyContinue | Stop-Process -Force
& ./habits.ps1
