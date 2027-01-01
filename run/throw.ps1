# The overview by mouse: a window carried to another place, to another workspace and to a new one, with a slow hand
# and with a quick one that lets go as it gets there; Esc in the middle; a click; the middle button. Needs the probe build.
param([string[]]$Exes = @('old', 'new'), [int]$Rounds = 4)
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Say([string]$what, [bool]$ok, $seen) { if ($ok) { $script:good++ } else { $script:bad++ }; "{0} | {1} | {2,-58} | {3}" -f $exe, $(if ($ok) { 'ok  ' } else { 'FAIL' }), $what, $seen }
# What the overview says: cards by number, and where each window is drawn, by title.
function Far {
  $f = @{ card = @{}; fresh = 0; spot = @{}; at = @{} }
  foreach ($l in (Loomc state)) {
    if ($l -match '^card (\d+) (-?\d+) (-?\d+) (\d+) (\d+) fresh=(\w+)') { $c = @([int]$Matches[2], [int]$Matches[3], [int]$Matches[4], [int]$Matches[5]); $f.card[[int]$Matches[1]] = $c; if ($Matches[6] -eq 'true') { $f.fresh = [int]$Matches[1] } }
    elseif ($l -match '^spot (\d+) (-?\d+) (-?\d+) (\d+) (\d+)') { $f.spot[[Cert]::Title([IntPtr][long]$Matches[1])] = @([int]$Matches[2], [int]$Matches[3], [int]$Matches[4], [int]$Matches[5]) }
  }
  $f
}
function Order { ((State).seats | Sort-Object Space, X | ForEach-Object { "$($_.Space)$($_.Title)" }) -join ' ' }
function Jump($x, $y) { [void][Cert]::SetCursorPos($x, $y); [Cert]::mouse_event(1, 0, 0, 0, $Z) }
function Carry($from, $to, [string]$hand) {
  Jump $from[0] $from[1]; Start-Sleep -Milliseconds 80; [Cert]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 40
  if ($hand -eq 'slow') { foreach ($i in 1..14) { Jump ($from[0] + [int](($to[0] - $from[0]) * $i / 14)) ($from[1] + [int](($to[1] - $from[1]) * $i / 14)); Start-Sleep -Milliseconds 16 }; Start-Sleep -Milliseconds 60 } else { Jump $to[0] $to[1]; Start-Sleep -Milliseconds 10 }
}
function Let-Go { [Cert]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep -Milliseconds 700 }
function Middle-Of($r, $part = 0.5) { @([int]($r[0] + $r[2] * $part), [int]($r[1] + $r[3] / 2)) }
foreach ($exe in $Exes) {
  Copy-Item "$exe.exe" loomwm.exe -Force; $good = 0; $bad = 0
  $forms = Forms 'A,B,C,D'; Start-Loom; Loom focus-last 500; Loom move-to-workspace-2 700; Loom workspace-1 800
  "$exe starts as $(Order)"
  foreach ($round in 1..$Rounds) { foreach ($hand in 'slow', 'quick') {
    # To the other end of its own workspace.
    Loom workspace-1 500; Loom focus-first 500; Loom overview 1100; $f = Far; $was = Order
    $mine = @((State).seats | Where-Object Space -eq 1 | Sort-Object X); $a = $mine[0].Title; $end = $mine[-1].Title
    Carry (Middle-Of $f.spot[$a]) (Middle-Of $f.spot[$end] 0.9) $hand; if ($round -eq 1) { Shot "$exe-$hand-end" }; Let-Go; $now = Order
    $on1 = @($now -split ' ' | Where-Object { $_[0] -eq '1' } | ForEach-Object { $_.Substring(1) })
    Say "$hand`: to the end of its workspace" ($on1[-1] -eq $a) "$was -> $now"
    # To the workspace below.
    $f = Far; if (-not $f.card.Count) { Loom overview 1100; $f = Far }; $was = Order; $w = $on1[0]
    Carry (Middle-Of $f.spot[$w]) (Middle-Of $f.card[2] 0.8) $hand; Let-Go; $now = Order
    Say "$hand`: to the workspace below" ($now -match "2$w") "$was -> $now"
    Loom overview 300; if ((Open-Now) -eq 'overview') { Loom overview 900 }
    # And back, by a new one.
    Loom workspace-2 800; Loom overview 1100; $f = Far; $was = Order
    Carry (Middle-Of $f.spot[$w]) (Middle-Of $f.card[$f.fresh]) $hand; Let-Go; $now = Order; $n = $f.fresh
    Say "$hand`: to a new workspace" ($now -match "$n$w") "$was -> $now (new: $n)"
    if ((Open-Now) -eq 'overview') { Loom overview 900 }
    Loom "workspace-$n" 700; Loom move-to-workspace-1 900; Loom workspace-1 600
  } }
  # Esc in the middle, and the button that comes up after it is no click.
  Loom overview 1100; $f = Far; $was = Order; $w = @($f.spot.Keys)[0]
  Carry (Middle-Of $f.spot[$w]) (Middle-Of $f.card[2] 0.8) 'slow'; Tap 0x1B; Start-Sleep -Milliseconds 300; Let-Go
  Say 'Esc puts it back and the overview stays' ((Order) -eq $was -and (Open-Now) -eq 'overview') "$was -> $(Order), open $(Open-Now)"
  # A click goes to the window; a shaky one too.
  $mine = @((State).seats | Where-Object Space -eq 1 | Sort-Object X); $f = Far; $t = $mine[-1].Title; $p = Middle-Of $f.spot[$t]
  Jump $p[0] $p[1]; Start-Sleep -Milliseconds 80; [Cert]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 30; Jump ($p[0] + 4) ($p[1] + 3); Let-Go; Start-Sleep -Milliseconds 400
  Say 'a shaky click goes to it' ((Front) -eq $t -and (Open-Now) -match '^nothing') "wanted $t, on $(Front), open $(Open-Now)"
  # The middle button closes it.
  Loom overview 1100; $f = Far; $p = Middle-Of $f.spot[$t]; Middle $p[0] $p[1]; Start-Sleep -Milliseconds 1200
  Say 'the middle button closes it and the overview stays' ((Order) -notmatch "\d$t" -and (Open-Now) -eq 'overview') "closed $t, left $(Order), open $(Open-Now)"
  Shot "$exe-after"; Tap 0x1B; Start-Sleep -Milliseconds 800
  Say 'and Esc leaves it' ((Open-Now) -match '^nothing') (Open-Now)
  "$exe | $good ok, $bad failed"; Loom quit 2000; Stop-Process $forms -ErrorAction SilentlyContinue; Start-Sleep 1
}
