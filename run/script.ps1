. ./stagehands.ps1
Add-Type -Namespace St -Name W -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowW(string c, string t); [DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr h);'
Settings "[look]`nappearance = `"dark`""
Set-Content env.ps1 ''
foreach ($i in 1..5) {
  if ($i -eq 3) { $q = Start-Process ./loomwm.exe -PassThru; Start-Sleep -Seconds 4; Open-Desk; Loom quit; Start-Sleep -Seconds 3; "now with five windows open" }
  $sw = [Diagnostics.Stopwatch]::StartNew(); $p = Start-Process ./loomwm.exe -PassThru -RedirectStandardError "../out/err$i.txt"
  while ($sw.ElapsedMilliseconds -lt 9000) { $h = [St.W]::FindWindowW('loomwm', 'loomwm'); if ($h -ne [IntPtr]::Zero -and [St.W]::IsWindowVisible($h)) { break }; Start-Sleep -Milliseconds 2 }
  "run $i islands on screen after $($sw.ElapsedMilliseconds) ms"; Start-Sleep -Seconds 3; Loom quit; $p.WaitForExit(6000) | Out-Null; Get-Content "../out/err$i.txt" | Where-Object { $_ -match 'START' }; Start-Sleep -Seconds 2
}
