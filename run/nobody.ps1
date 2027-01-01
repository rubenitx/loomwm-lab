# Nobody has the keyboard: a program lets go of it and gives it to nobody, which Windows allows. The window in
# hand must have it back a moment later, and never while an island is open or loomwm is paused.
. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
Set-Content "$env:TEMP\cert-let.ps1" @'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace L -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr SetActiveWindow(System.IntPtr h);'
$f = New-Object System.Windows.Forms.Form; $f.Text = 'Lets go'; $f.Size = New-Object System.Drawing.Size 520, 380
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 40
$t.Add_Tick({ if (Test-Path "$env:TEMP\let.flag") { Remove-Item "$env:TEMP\let.flag"; [void][L.W]::SetActiveWindow([IntPtr]::Zero); $f.Left += 30; $f.Left -= 30 } })
$t.Start(); [System.Windows.Forms.Application]::Run($f)
'@
foreach ($exe in 'old', 'new') {
  Copy-Item "$exe.exe" loomwm.exe -Force; $two = Forms 'C1,C2'
  $one = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\cert-let.ps1" -PassThru; Start-Sleep 4
  Start-Loom; Loom focus-last 900
  foreach ($case in 'at rest', 'paused', 'at rest again') {
    if ($case -eq 'paused') { Loom pause 900 }
    [void][Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, 'Lets go')); Start-Sleep 1; $was = Front
    Set-Content "$env:TEMP\let.flag" 1
    $trail = foreach ($i in 1..25) { Start-Sleep -Milliseconds 60; $h = [Cert]::GetForegroundWindow(); if ($h -eq $Z) { 'nobody' } else { [Cert]::Title($h) } }
    "{0} | {1,-14} | before: {2} | then: {3}" -f $exe, $case, $was, (($trail | Group-Object | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ', ')
    if ($case -eq 'paused') { Loom pause 900 }
  }
  Loom quit 2000; Stop-Process $two, $one; Start-Sleep 1
}
