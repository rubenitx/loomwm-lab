# Who has a seat on a desk where nothing has been opened: windows of Windows itself must not.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
foreach ($exe in Get-ChildItem *.exe | Where-Object Name -match '^(s18|s21)\.exe$') {
  Copy-Item $exe.Name loomwm.exe -Force; "======== $($exe.Name)"; Start-Loom; (State).lines | Where-Object { $_ -match '^[* ] w|^known' }
  Loom workspace-2 900; "in workspace 2:"; (State).lines | Where-Object { $_ -match '^[* ] w' }; Shot "$($exe.BaseName)"
  Loom quit 2000
}
