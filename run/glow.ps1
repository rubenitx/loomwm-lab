# With the "aura" mark: the light is always right under the window in hand, also when that one is under what floats.
param([string[]]$Exes = @('loomwm'), [int]$Rounds = 6)
. ./certify-lib.ps1
Add-Type -Namespace S -Name Z -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr GetWindow(System.IntPtr h, uint c); [DllImport("user32.dll")] public static extern System.IntPtr GetTopWindow(System.IntPtr h);'
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /out:births.exe births.cs
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
function Stack { $o = @(); $h = [S.Z]::GetTopWindow($Z); while ($h -ne $Z) { if ([Cert]::IsWindowVisible($h)) { $t = [Cert]::Title($h); if ($t -in 'C1', 'C2', 'C3', 'Floats', 'loomwm light') { $o += $(if ($t -eq 'loomwm light') { 'LIGHT' } else { $t }) } }; $h = [S.Z]::GetWindow($h, 2) }; $o }
function Say([string]$what) {
  $s = @(Stack); $f = Front; $i = [array]::IndexOf($s, $f); $ok = $i -ge 0 -and $s[$i + 1] -eq 'LIGHT' -and ($f -eq 'Floats' -or [array]::IndexOf($s, 'Floats') -lt $i)
  if ($ok) { $script:good++ } else { $script:bad++ }; "{0} | {1,-46} | on {2,-7} | {3}" -f $(if ($ok) { 'ok  ' } else { 'FAIL' }), $what, $f, ($s -join ' ')
}
$forms = Forms 'C1,C2,C3'; $good = 0; $bad = 0
Start-Loom "[look]`nfocus = `"aura`"`nlight = `"#ff3b6b`""
$p = Start-Process ./births.exe -ArgumentList 'fixed-size', '"Floats"' -PassThru; Start-Sleep 2
$h = [Cert]::FindWindowW('Born', 'Floats'); $r = [int[]]::new(4); [void][Cert]::GetWindowRect($h, $r)
Say 'just opened'
foreach ($n in 1..$Rounds) {
  foreach ($t in @((State).seats | Where-Object { $_.Kind -eq 'Tiled' -and $_.X -ge 0 -and $_.X -lt 1900 })) { Click ($t.X + $t.W - 60) ($t.Y + $t.H - 60); Start-Sleep -Milliseconds 700; Say "click on $($t.Title)" }
  Click ([int](($r[0] + $r[2]) / 2)) ($r[3] - 40); Start-Sleep -Milliseconds 700; Say 'click on what floats'
  foreach ($c in 'focus-first', 'focus-right', 'focus-left') { Loom $c 800; Say $c }
  # From the desktop back to the one that was in hand: nothing changes in the model.
  $was = Front; [void][Cert]::SetForegroundWindow([Cert]::FindWindowW('Shell_TrayWnd', [NullString]::Value)); Start-Sleep -Milliseconds 300; $t = @((State).seats | Where-Object Title -eq $was)[0]; Click ($t.X + $t.W - 60) ($t.Y + $t.H - 60); Start-Sleep -Milliseconds 700; Say "the taskbar and back to $was"
  if ($n -le 2) { Shot "glow-$n" }
  Loom workspace-2 700; Loom workspace-1 1000; Say 'another workspace and back'
}
"$good ok, $bad failed"; Loom quit 1500; Stop-Process $forms, $p -ErrorAction SilentlyContinue
