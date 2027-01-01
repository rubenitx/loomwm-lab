# The welcome chosen in the search just after searching for other things: how long until it is there. What the search
# has asked for (icons of programs that had never been seen) has nothing to do with it.
param([string[]]$Exes = @('old', 'new'))
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
foreach ($exe in $Exes) {
  Copy-Item "$exe.exe" loomwm.exe -Force; $all = @()
  foreach ($letters in 'a', 'e', 'i', 'o', 's', 'a e i o', 'r t n c', 's m d p') {
    Start-Loom; Loom search 500; foreach ($l in $letters -split ' ') { [System.Windows.Forms.SendKeys]::SendWait("{BACKSPACE}$l"); Start-Sleep -Milliseconds 60 }
    $w = [Diagnostics.Stopwatch]::StartNew(); Loomc welcome | Out-Null
    while ((Open-Now) -notmatch '^welcome' -and $w.ElapsedMilliseconds -lt 4000) { Start-Sleep -Milliseconds 5 }
    $all += [int]$w.ElapsedMilliseconds; Loom quit 1200
  }
  "$exe | $($all -join ' ') ms | worst $(($all | Measure-Object -Maximum).Maximum)"
}
Stop-Process $forms
