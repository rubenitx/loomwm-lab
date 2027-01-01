# What Java itself does in full screen, without loomwm.
. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
. ./prog.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
& "$env:JAVA_HOME_8_X64\bin\javac.exe" -d . Sw.java
function Tell($c) { Set-Content sw.cmd $c; Start-Sleep -Milliseconds 300 }
Add-Type -Namespace Lab -Name R -MemberDefinition '[DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, int[] r);'
foreach ($j in $env:JAVA_HOME_8_X64, $env:JAVA_HOME_17_X64) {
  $a = Arrive 'javaw' { Start-Process "$j\bin\javaw.exe" -ArgumentList '-cp', '.', 'Sw', 'sw.cmd' } 'Swing - Main'
  foreach ($c in 'none', 'full', 'unfull') { if ($c -ne 'none') { Tell $c }; Start-Sleep -Seconds 2; $r = [int[]]::new(4); [void][Lab.R]::GetWindowRect([IntPtr]$a.H, $r); $w = [Px]::Get([IntPtr]$a.H); "$j $c : rect $($r -join ',') frame $($w.At) style=$('{0:x8}' -f $w.Style) ex=$('{0:x8}' -f $w.Ex) zoom=$($w.Zoom)" }
  Get-Process javaw | Stop-Process -Force; Start-Sleep -Seconds 1
}
