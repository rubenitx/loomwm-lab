New-Item -ItemType Directory -Force dist | Out-Null; Copy-Item loomwm.exe, loomc.exe dist/
& ./e2e-tools/run.ps1 -Bin dist -Out ../out/e2e
"exit: $LASTEXITCODE"
