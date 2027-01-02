# The gap slider dragged to its end many times, at different paces. When a drag is lost it says who had the mouse
# and the keyboard at each step. Needs the probe build.
param([int]$Times = 300, [int]$Seed = 1, [int]$Tail = 15)
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Gap { if ((Get-Content $Toml -Raw) -match '(?m)^\s*gap\s*=\s*(\d+)') { [int]$Matches[1] } else { -1 } }
# active, focus, capture of the thread of loomwm, and the foreground window.
function Who {
  $h = [Cert]::FindWindowW('loomwm', 'loomwm control'); $p = 0u; $t = [Cert]::GetWindowThreadProcessId($h, [ref]$p)
  $i = [long[]]::new(9); $i[0] = 72; [void][Cert]::GetGUIThreadInfo($t, $i)
  "capture=$($i[3]) '$([Cert]::Title([IntPtr]$i[3]))' focus='$([Cert]::Title([IntPtr]$i[2]))' front='$(Front)'"
}
$rand = [Random]::new($Seed)
$forms = Forms 'C1,C2,C3'
Start-Loom; [Cert]::Start(); Loom settings 1200
$p = (State).press | Where-Object Tap -match 'Slider\.Gap' | Select-Object -First 1
"slider at $($p.X),$($p.Y) $($p.W) wide"
$lost = 0
foreach ($n in 1..$Times) {
  $wait = @(0, 0, 20, 60, 90, 110, 130, 150, 200, 320)[$rand.Next(10)]; $after = @(0, 0, 0, 40, 120)[$rand.Next(5)]; $steps = @(1, 1, 1, 4)[$rand.Next(4)]
  $y = $p.Y; $x = $p.X
  [void][Cert]::SetCursorPos($x, $y); [Cert]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 60
  [Cert]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds (20 + $wait); $a = Who
  foreach ($i in 1..$steps) { [void][Cert]::SetCursorPos($x + [int](200 * $i / $steps), $y); [Cert]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 12 }
  Start-Sleep -Milliseconds $after; $b = Who
  [Cert]::mouse_event(4, 0, 0, 0, $Z)
  $w = [Diagnostics.Stopwatch]::StartNew(); while ((Gap) -ne 40 -and $w.ElapsedMilliseconds -lt 2500) { Start-Sleep -Milliseconds 20 }
  if ((Gap) -ne 40) { $lost++; "LOST $n gap=$(Gap) wait=$wait after=$after steps=$steps"; "   pressed: $a"; "   dragged: $b"; "   now:     $(Who) open=$(Open-Now)"; Shot "lost-$n" }
  # Back to 12 with a click, sometimes while the last change is still being written.
  Start-Sleep -Milliseconds @(0, 30, 80, 140, 200, 400)[$rand.Next(6)]
  Click ($x - 95 + 61) $y; $w.Restart(); while ((Gap) -ne 12 -and $w.ElapsedMilliseconds -lt 2500) { Start-Sleep -Milliseconds 20 }
  if ((Gap) -ne 12) { $lost++; "LOST click $n gap=$(Gap): $(Who)"; Get-Content "$Out/err-*.txt" | Select-Object -Last 45 | ForEach-Object { "      $_" } }
}
"$Times drags, $lost lost"
[Cert]::Stop(); [Cert]::Report('answers'); [Cert]::Worst(6)
Loom quit 1500; Stop-Process $forms
Get-Content "$Out/err-*.txt" | Select-Object -Last $Tail
