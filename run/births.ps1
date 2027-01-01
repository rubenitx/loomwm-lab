# Programs that are born in odd ways must end like any other: on the strip or floating, in their workspace and
# in no other, in sight, with the keyboard, and in the island. Needs births.cs beside it.
param([string[]]$Exes = @('old', 'new'))
. ./certify-lib.ps1
Add-Type -Namespace S -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr WindowFromPoint(long p); [DllImport("user32.dll")] public static extern System.IntPtr GetAncestor(System.IntPtr h, uint f);'
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /out:births.exe births.cs
$ways = 'plain', 'cloaked-short', 'cloaked-long', 'cloaked-before', 'on-top-first', 'untitled-first', 'tool-first', 'hidden-first', 'splash-same-window', 'disabled-first', 'faded-in', 'fixed-size', 'frameless', 'frameless-bare', 'frameless-see-through', 'frameless-resizable', 'owned-by-hidden', 'owned-by-hidden-plain', 'full-at-birth', 'hides-to-full'
function Under($h) { $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); $x = [int](($r[0] + $r[2]) / 2); $y = [int](($r[1] + $r[3]) / 2); [S.W]::GetAncestor([S.W]::WindowFromPoint(([long]$y -shl 32) -bor [long][uint32]$x), 2) -eq $h }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
foreach ($exe in $Exes) {
  Copy-Item "$exe.exe" loomwm.exe -Force; Start-Loom; $good = 0
  foreach ($way in $ways) {
    Loom workspace-2 500; $name = "Born $way"
    $p = Start-Process ./births.exe -ArgumentList $way, "`"$name`"" -PassThru; Start-Sleep -Milliseconds 6500
    $h = [Cert]::FindWindowW('Born', $name); $seat = @((State).seats | Where-Object Title -eq $name)[0]
    $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); $right = $way -notmatch 'full' -or ($seat.Kind -eq 'Fullscreen' -and ($r -join ',') -eq '0,0,1920,1080')
    $seen = (Under $h) -and $right; $front = [Cert]::GetForegroundWindow() -eq $h; $icon = [bool]@((State).press | Where-Object Tap -match "Window \{ 0: $h \}").Count
    Loom workspace-1 900; $elsewhere = Under $h; $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r); $gone = -not ($r[0] -lt 1900 -and $r[2] -gt 20 -and $r[1] -lt 1060 -and $r[3] -gt 20)
    $then = @((State).lines | Where-Object { $_ -match [regex]::Escape($name) }) -join ' / '
    Loom workspace-2 900; $back = Under $h
    $ok = $seat -and $seen -and $front -and $icon -and $gone -and $back; if ($ok) { $good++ }
    "{0} | {1,-22} | {2} {3,-8} in sight {4,-5} keyboard {5,-5} icon {6,-5} away with its workspace {7,-5} and back {8}" -f $exe, $way, $(if ($ok) { 'ok  ' } else { 'FAIL' }), $seat.Kind, $seen, $front, $icon, $gone, $back
    if (-not $ok) { "        in workspace 1: $($r -join ',') $then" }
    Stop-Process $p -Force; Start-Sleep -Milliseconds 500
  }
  "$exe | $good of $($ways.Count)"
  # What belongs to no workspace closes in an empty one: you stay there. By its own button, and killed.
  foreach ($how in 'closed', 'killed', 'closed with another window there', 'the last window of the workspace closes') {
    Loom workspace-2 700; $way = if ($how -match 'last') { 'plain' } else { 'on-top' }
    if ($how -match 'another') { $q = Start-Process ./births.exe -ArgumentList 'plain', 'Beside' -PassThru; Start-Sleep 2 }
    $p = Start-Process ./births.exe -ArgumentList $way, 'Note' -PassThru; Start-Sleep 2; $front = Front
    if ($how -eq 'killed') { Stop-Process $p -Force } else { [void][Cert]::PostMessageW([Cert]::FindWindowW('Born', 'Note'), 0x10, $Z, $Z) }
    Start-Sleep -Milliseconds 1500; $s = State; $shows = ($s.lines | Where-Object { $_ -match '^monitor' }) -replace '.*shows ', ''
    "{0} | {1,-42} | the keyboard was on {2}, now on {3}; workspace in view: {4}" -f $exe, $how, $front, (Front), $shows
    if ($how -match 'another') { Stop-Process $q -Force; Start-Sleep 1 }
  }
  # And going somewhere on purpose from an empty workspace still works: Alt Tab, and a window that asks for it.
  Loom workspace-2 900; Down 0x12; Start-Sleep -Milliseconds 120; Tap 0x09 60; Start-Sleep -Milliseconds 500; Up 0x12; Start-Sleep -Milliseconds 1200
  "$exe | alt tab from an empty workspace: on $(Front), workspace in view: $(((State).lines | Where-Object { $_ -match '^monitor' }) -replace '.*shows ', '')"
  Loom quit 2000
}
Stop-Process $forms
