# A look at what is not on the screen: another workspace and a window further along, from the island, and the
# window chosen in the search, beside it. Each with the pointer, as a hand would.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$fail = 0; $good = 0
function Check([string]$what, [bool]$ok) { if ($ok) { $script:good++; "ok   $what" } else { $script:fail++; "FAIL $what"; Shot ("fail-" + ($what -replace '\W+', '-')) } }
function Strip-Of($y0 = 60, $y1 = 330) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object System.Drawing.Bitmap $b.Width, ($y1 - $y0)
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen(0, $y0, 0, 0, $i.Size); $g.Dispose(); $i
}
# How many of the points looked at differ between two pictures of that part of the screen.
function Differ($a, $b) { $n = 0; for ($x = 200; $x -lt $a.Width - 20; $x += 12) { for ($y = 4; $y -lt $a.Height - 4; $y += 12) { $p = $a.GetPixel($x, $y); $q = $b.GetPixel($x, $y); if ([math]::Abs($p.R - $q.R) + [math]::Abs($p.G - $q.G) + [math]::Abs($p.B - $q.B) -gt 40) { $n++ } } }; $n }
function Place([string]$like) { @((State).press | Where-Object { $_.Tap -like $like }) }
function Mem { $p = Get-Process -Id (Running)[0].ProcessId; "{0:0.0} MB private, {1} handles" -f ($p.PrivateMemorySize64/1MB), $p.HandleCount }
function Away { Move-To 960 980; Start-Sleep -Milliseconds 700 }
$forms = Forms 'G1,G2,G3,G4,G5,G6'
Start-Loom "[look]`n[[workspace]]`nnumber = 2`nname = `"Mail`"`nicon = `"mail`""
foreach ($w in 'G5', 'G6') { [void][Cert]::SetForegroundWindow([Cert]::FindWindowW([NullString]::Value, $w)); Start-Sleep -Milliseconds 500; Loom "move-to-workspace-$(if ($w -eq 'G5') { 2 } else { 3 })" }
Loom workspace-1; Loom focus-first 900; Away
$rest = Strip-Of
# 1. Another workspace: not at once, then there; another one in its place at once; and gone after leaving.
$two = (Place '*Space { 0: 2 }*')[0]; $three = (Place '*Space { 0: 3 }*')[0]; $one = (Place '*Space { 0: 1 }*')[0]
Move-To $two.X $two.Y; Start-Sleep -Milliseconds 120; Check 'nothing at once' ((Differ $rest (Strip-Of)) -eq 0)
Start-Sleep -Milliseconds 800; $seen = Strip-Of; Shot two; Check 'the workspace of the number pointed at is seen' ((Differ $rest $seen) -gt 200)
Move-To $three.X $three.Y; Start-Sleep -Milliseconds 700; $next = Strip-Of; Shot three; Check 'the next one takes its place' ((Differ $rest $next) -gt 200 -and (Differ $seen $next) -gt 60)
Away; Check 'it goes when the pointer leaves' ((Differ $rest (Strip-Of)) -eq 0)
Move-To $one.X $one.Y; Start-Sleep 1; Check 'the one on the screen is not repeated' ((Differ $rest (Strip-Of)) -eq 0); Away
# 2. A window further along the strip; one in sight, no.
$s = State; $seats = @($s.seats | Where-Object { $_.Space -eq 1 }); $cells = @($s.press | Where-Object { $_.Tap -like '*Window*' } | Select-Object -First $seats.Count)
Move-To $cells[-1].X $cells[-1].Y; Start-Sleep 1; Shot along; Check 'a window further along is seen from its icon' ((Differ $rest (Strip-Of)) -gt 150); Away
Move-To $cells[0].X $cells[0].Y; Start-Sleep 1; Check 'one in sight is not repeated' ((Differ $rest (Strip-Of)) -eq 0); Away
# 3. A click still goes there, and nothing stays behind.
Move-To $two.X $two.Y; Start-Sleep -Milliseconds 800; Click $two.X $two.Y; Start-Sleep 1; Check 'a click goes to the workspace' ((@((State).lines | Where-Object { $_ -match 'G5' -and $_ -match 'shown=true' })).Count -eq 1); Shot gone
Away; Loom workspace-1 900; Check 'nothing stays behind' ((Differ $rest (Strip-Of)) -lt 12)
# 4. By the keyboard while it is open: it goes away by itself.
Move-To $two.X $two.Y; Start-Sleep -Milliseconds 800; Loom workspace-2 1200; Shot keyed; Loom workspace-1 1000; Away
# 5. The search: what is chosen is seen beside it, the arrows change it and pressing it goes there.
Loom search 900; Shot search; $s = State; $beside = @($s.press | Where-Object { $_.Tap -like '*Found*' -and $_.X -gt 1290 })
Check 'the chosen window is seen beside the search' ($beside.Count -eq 1)
$a = Strip-Of 70 400; Tap 0x28; Start-Sleep -Milliseconds 700; $b = Strip-Of 70 400; Check 'the arrows change it' ((Differ $a $b) -gt 20)
$s = State; $pick = [int](($s.lines | Where-Object { $_ -match '^typed .*pick (\d+)' } | ForEach-Object { $Matches[1] }) | Select-Object -First 1); $title = $s.found[$pick].Detail; if (-not $title) { $title = $s.found[$pick].Title }
$beside = @($s.press | Where-Object { $_.Tap -like '*Found*' -and $_.X -gt 1290 })
if ($beside.Count) { Click $beside[0].X $beside[0].Y; Start-Sleep 1; Check "pressing it goes to that window ($title)" ((Front) -eq $title -or "$((State).seats | Where-Object Focus | ForEach-Object Title)" -like "*$title*") }
Loom workspace-1 600; Loom focus-first 600
Loom search 700; [System.Windows.Forms.SendKeys]::SendWait('12*3'); Start-Sleep -Milliseconds 800; Check 'what is not a window has nothing beside it' (@((State).press | Where-Object { $_.Tap -like '*Found*' -and $_.X -gt 1290 }).Count -eq 0); Shot sum; Tap 0x1B; Start-Sleep 1
# 6. Turned off.
Set-Content $Toml "[look]`n[island]`npeek = false"; Start-Sleep 2; Away; $rest = Strip-Of; $two = @(Place '*Space { 0: 2 }*')[0]
if ($two) { Move-To $two.X $two.Y; Start-Sleep 1; Check 'off, there is none' ((Differ $rest (Strip-Of)) -eq 0) }
Loom search 900; Check 'off, nor beside the search' (@((State).press | Where-Object { $_.Tap -like '*Found*' -and $_.X -gt 1290 }).Count -eq 0); Tap 0x1B
Set-Content $Toml "[look]"; Start-Sleep 2; Away
# 7. Many times over: what it takes it gives back, and it answers.
$at = @(Place '*Space { 0: *') + @(Place '*Window*'); "before: $(Mem)"; [Cert]::Start()
foreach ($i in 1..300) { [Cert]::Doing = "glimpse $i"; $p = $at[(Get-Random -Maximum $at.Count)]; Move-To $p.X $p.Y; Start-Sleep -Milliseconds (Get-Random -Minimum 30 -Maximum 600); if ($i % 20 -eq 0) { Away }; if ($i % 100 -eq 0) { "after $i`: $(Mem)" } }
[Cert]::Stop(); [Cert]::Report('the loop while it goes on'); [Cert]::Worst(4)
Away; Start-Sleep 3; "at rest: $(Mem)"
$id = (Running)[0].ProcessId; $c = (Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds; Start-Sleep 10; "{0:0} ms of processor in 10 s at rest" -f ((Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds - $c)
# 8. One that is closed while it is seen.
$two = @(Place '*Space { 0: 2 }*')[0]; if ($two) { Move-To $two.X $two.Y; Start-Sleep 1; [void][Cert]::PostMessageW([Cert]::FindWindowW([NullString]::Value, 'G5'), 0x10, $Z, $Z); Start-Sleep 1; Shot closed; Away }
Check 'still there' ((Running).Count -eq 1)
"$good good, $fail bad"; Loom quit 1500
