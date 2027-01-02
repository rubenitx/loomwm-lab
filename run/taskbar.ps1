# The icon of the program in the taskbar and in the Explorer. A window of PowerShell takes its button from
# PowerShell, so a little program of its own is made that carries our .ico as loomwm.exe does.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
New-Item -ItemType Directory -Force "$env:TEMP\lw" | Out-Null
@'
using System.Windows.Forms; using System.Drawing;
static class P { [System.STAThread] static void Main() { var f = new Form(); f.Text = "loomwm"; f.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); f.Icon = new Icon(System.IO.Path.Combine(Application.StartupPath, "loomwm.ico")); Application.Run(f); } }
'@ | Set-Content "$env:TEMP\lw\p.cs"
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe "/out:$env:TEMP\lw\loomwm-icon.exe" "/win32icon:$Bin\loomwm.ico" "$env:TEMP\lw\p.cs"
Copy-Item "$Bin\loomwm.ico", "$Bin\loomwm.exe" "$env:TEMP\lw\"
$p = Start-Process "$env:TEMP\lw\loomwm-icon.exe" -PassThru; Start-Sleep -Seconds 3; Shot 'taskbar'; Stop-Process $p
Start-Process explorer.exe "$env:TEMP\lw"; Start-Sleep -Seconds 4; Shot 'explorer'
