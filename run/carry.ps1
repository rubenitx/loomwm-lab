# Icons carried along the island with the mouse: another place, another workspace, a new one, and back.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$fail = 0; $good = 0
function Check([string]$what, [bool]$ok) { if ($ok) { $script:good++; "ok   $what" } else { $script:fail++; "FAIL $what"; Shot ("fail-" + ($what -replace '\W+', '-')) } }
function Ids { $m = @{}; foreach ($l in (State).lines) { if ($l -match '^known (\d+) .* title=(.*)$') { $m[$Matches[2]] = $Matches[1] } }; $m }
function Icon([string]$title) { $id = (Ids)[$title]; @((State).press | Where-Object { $_.Tap -match "Window \{ 0: $id \}" })[0] }
function Number([int]$n) { @((State).press | Where-Object { $_.Tap -match "Space \{ 0: $n \}" })[0] }
# The strip of a workspace, from left to right.
function Line([int]$n) { (@((State).seats | Where-Object { $_.Space -eq $n -and $_.Kind -eq 'Tiled' } | Sort-Object X) | ForEach-Object Title) -join ' ' }
function Here { [int]((State).lines | Where-Object { $_ -match '^monitor .*space (\d+)' -or $_ -match '^monitor .* shows? (\d+)' } | ForEach-Object { $Matches[1] } | Select-Object -First 1) }
function Away { Move-To 960 980; Start-Sleep -Milliseconds 600 }
# Takes what is at $p to $x, $y in steps, as a hand does, and lets it go there.
function Carry($p, $x, $y, $steps = 24, $wait = 12, $stay = 0, $shot = '') {
  Move-To $p.X $p.Y; Start-Sleep -Milliseconds 120; [Cert]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 60
  for ($i = 1; $i -le $steps; $i++) { [void][Cert]::SetCursorPos([int]($p.X + ($x - $p.X) * $i / $steps), [int]($p.Y + ($y - $p.Y) * $i / $steps)); [Cert]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds $wait; if ($shot -and $i -eq [int]($steps / 2)) { Shot "$shot-half" } }
  if ($stay) { Start-Sleep -Milliseconds $stay }; if ($shot) { Shot $shot }
  [Cert]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep -Milliseconds 900
}
$forms = Forms 'C1,C2,C3,C4,C5'
Start-Loom "[look]`nappearance = `"dark`""
[void][Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, 'C5')); Start-Sleep -Milliseconds 500; Loom move-to-workspace-2; Loom workspace-1; Loom focus-first 900; Away
"start: [$(Line 1)] [$(Line 2)]"; (State).lines | Where-Object { $_ -match '^monitor' } | Select-Object -First 2
$start = Line 1
# 1. Another place in its own workspace.
$a = Icon C1; $b = Icon C3; Carry $a ($b.X + 5) $b.Y 24 12 250 place; Away; "now: [$(Line 1)]"; Check 'an icon takes the place it is left on' ((Line 1) -eq 'C2 C3 C1 C4')
$a = Icon C1; $b = Icon C2; Carry $a ($b.X - 12) $b.Y; Away; Check 'and goes back to the first place' ((Line 1) -eq $start)
# 2. To another workspace: it goes, we stay, and what was there is seen meanwhile.
$a = Icon C2; $n = Number 2; Carry $a ($n.X + 8) $n.Y 24 12 800 other; Away; "now: [$(Line 1)] [$(Line 2)]"
Check 'left on another workspace the window goes there' ((Line 1) -eq 'C1 C3 C4' -and (Line 2) -match 'C2' -and (Line 2) -match 'C5')
Check 'and we stay' (@((State).seats | Where-Object { $_.Shown }).Count -eq 3)
# 3. To a new one, past the last.
$a = Icon C3; $n = Number 2; Carry $a ($n.X + 60) $n.Y 30 12 250 new; Away; "now: [$(Line 1)] [$(Line 3)]"; Check 'past the last there is a new one' ((Line 3) -eq 'C3' -and (Line 1) -eq 'C1 C4')
# 4. Far from the island it goes back; and a click is still a click.
$a = Icon C4; Carry $a ($a.X + 60) 420 20 12 200 far; Away; Check 'let go of far away it goes back' ((Line 1) -eq 'C1 C4')
$a = Icon C4; Click $a.X $a.Y; Start-Sleep -Milliseconds 700; Check 'a click goes to the window' ((Front) -eq 'C4'); Away
$a = Icon C1; Move-To $a.X $a.Y; Start-Sleep -Milliseconds 100; [Cert]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 40; Move-To ($a.X + 3) $a.Y; [Cert]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep -Milliseconds 700; Check 'a hand that shakes still clicks' ((Front) -eq 'C1'); Away
# 5. The way back.
foreach ($i in 1..2) { Loom undo 900 }; "undone: [$(Line 1)] [$(Line 2)] [$(Line 3)]"; Check 'undo brings each one back' ((Line 1) -eq $start -and (Line 2) -eq 'C5')
# 6. The one that came last is in hand when you go there.
$a = Icon C4; $n = Number 2; Carry $a ($n.X + 8) $n.Y; Away; Loom workspace-2 900; Check 'there, the last one is in hand' ((Front) -eq 'C4'); Loom workspace-1 900
# 7. At random, a hundred times: none is lost, and it answers.
function Mem { $p = Get-Process -Id (Running)[0].ProcessId; "{0:0.0} MB private, {1} handles" -f ($p.PrivateMemorySize64/1MB), $p.HandleCount }
"before: $(Mem)"; [Cert]::Start(); $lost = 0
foreach ($i in 1..100) {
  [Cert]::Doing = "carry $i"; $s = @((State).press | Where-Object { $_.Tap -match 'Window' -and $_.Y -lt 50 }); if (-not $s.Count) { Loom "workspace-$(Get-Random -Minimum 1 -Maximum 4)" 500; continue }
  $p = $s[(Get-Random -Maximum $s.Count)]; Carry $p (Get-Random -Minimum 760 -Maximum 1160) (Get-Random -Minimum 10 -Maximum 60) (Get-Random -Minimum 3 -Maximum 14) (Get-Random -Minimum 4 -Maximum 16)
  if (@((State).seats).Count -ne 5) { $lost++ }
  if ($i % 9 -eq 0) { Loom "workspace-$(Get-Random -Minimum 1 -Maximum 4)" 500 }
  if ($i % 13 -eq 0) { Loom undo 500 }
}
[Cert]::Stop(); [Cert]::Report('the loop while it goes on'); [Cert]::Worst(4); Check 'none is lost in a hundred' ($lost -eq 0); Away; "after: $(Mem)"
# 8. A window that closes while it is carried.
Loom workspace-1 700; $s = @((State).press | Where-Object { $_.Tap -match 'Window' -and $_.Y -lt 50 })[0]; $id = [int64]([regex]::Match($s.Tap, '0: (\d+)').Groups[1].Value)
Move-To $s.X $s.Y; [Cert]::mouse_event(2, 0, 0, 0, $Z); Move-To ($s.X + 30) $s.Y; Start-Sleep -Milliseconds 200; [void][Cert]::PostMessageW([IntPtr]$id, 0x10, $Z, $Z); Start-Sleep -Milliseconds 700; Move-To ($s.X + 60) $s.Y; [Cert]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 1
Check 'it closes in our hand and nothing happens' ((Running).Count -eq 1 -and @((State).seats).Count -eq 4); Shot end
"$good good, $fail bad"; Loom quit 1500
