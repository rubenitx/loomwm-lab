. ./lib.ps1
. ./mouse.ps1
Add-Type -Namespace Lab -Name K -MemberDefinition @"
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowExW(System.IntPtr p, System.IntPtr a, string c, string t);
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c);
[DllImport("user32.dll")] public static extern bool ShowWindowAsync(System.IntPtr h, int c);
[DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr h, System.IntPtr a, int x, int y, int w, int he, uint f);
[DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, int[] r);
[DllImport("user32.dll")] public static extern bool IsIconic(System.IntPtr h);
[DllImport("user32.dll")] public static extern bool IsWindow(System.IntPtr h);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr h);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr h);
[DllImport("user32.dll")] public static extern bool RegisterHotKey(System.IntPtr h, int id, uint mods, uint vk);
[DllImport("user32.dll")] public static extern bool UnregisterHotKey(System.IntPtr h, int id);
[DllImport("user32.dll")] public static extern System.IntPtr GetWindowLongPtrW(System.IntPtr h, int i);
[DllImport("ntdll.dll")] public static extern int NtSuspendProcess(System.IntPtr h);
"@
function W([string]$t) { [Lab.U]::FindWindowW([NullString]::Value, $t) }
function Rc($h) { $r = [int[]]::new(4); [void][Lab.K]::GetWindowRect($h, $r); New-Object System.Drawing.Rectangle $r[0], $r[1], ($r[2]-$r[0]), ($r[3]-$r[1]) }
function Seen($h) { $r = Rc $h; foreach ($s in [System.Windows.Forms.Screen]::AllScreens) { if ($s.Bounds.IntersectsWith($r)) { return $true } }; $false }
function At($t) { $r = Rc (W $t); "$($r.X),$($r.Y) $($r.Width)x$($r.Height)" }
function Check($what, [bool]$ok, $seen = '') { "  {0} [{1}] {2} {3}" -f $(if ($ok) { 'ok  ' } else { 'FAIL' }), $script:build, $what, $(if (-not $ok) { $seen }) }
function C([string]$cmd) { & "$script:dir/loomc.exe" $cmd | Out-Null; Start-Sleep -Milliseconds 700 }
function State { & "$script:dir/loomc.exe" state | Where-Object { $_ -match '^[* ] w' } }
function Strip { (State | ForEach-Object { $(if ($_ -match '^\*') { '*' }) + ($_ -replace '.*\| ', '') }) -join ' ' }
Set-Content forms.ps1 @'
param([string]$Prefix = 'W', [int]$N = 5)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$all = @(foreach ($i in 1..$N) { $f = New-Object System.Windows.Forms.Form; $f.Text = "$Prefix$i"; $f.StartPosition = 'Manual'; $f.Size = New-Object System.Drawing.Size 500, 400; $f.Location = New-Object System.Drawing.Point (40 * $i), (60 * $i); $f.Show(); $f })
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 200
$t.Add_Tick({
  if (Test-Path box.txt) { Remove-Item box.txt; [System.Windows.Forms.MessageBox]::Show($all[$N - 1], 'hello', "Box of $Prefix$N") | Out-Null }
  if (Test-Path dlg.txt) { Remove-Item dlg.txt; $d = New-Object System.Windows.Forms.Form; $d.Text = "Dialog of $Prefix$N"; $d.Size = New-Object System.Drawing.Size 300, 200; $d.StartPosition = 'CenterScreen'; $d.Show($all[$N - 1]) }
  if (Test-Path palette.txt) { Remove-Item palette.txt; $p = New-Object System.Windows.Forms.Form; $p.Text = 'Palette'; $p.Size = New-Object System.Drawing.Size 250, 150; $p.StartPosition = 'Manual'; $p.Location = New-Object System.Drawing.Point 150, 300; $p.Show($all[0]) }
})
$t.Start()
[System.Windows.Forms.Application]::Run()
'@
function Forms($prefix = 'W', $n = 5) {
  $p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path forms.ps1).Path, '-Prefix', $prefix, '-N', $n -WorkingDirectory $PWD -PassThru
  foreach ($t in 1..60) { if ((W "$prefix$n") -ne [IntPtr]::Zero) { break }; Start-Sleep -Milliseconds 300 }
  Start-Sleep -Milliseconds 700; $p
}
function Begin-Case($build, $toml = '[look]') {
  $script:build = $build; $script:dir = if ($build -eq 'base') { "$PWD/base" } else { "$PWD" }
  Get-Process loomwm -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 500
  New-Item -ItemType Directory -Force "$env:APPDATA\loomwm", "$env:LOCALAPPDATA\loomwm" | Out-Null
  if ($toml -ne $null) { Set-Content "$env:APPDATA\loomwm\settings.toml" $toml }
  Remove-Item "$env:LOCALAPPDATA\loomwm\desk.txt", box.txt, palette.txt, dlg.txt -ErrorAction SilentlyContinue
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Milliseconds 500
}
function Start-Loom { $script:loom = Start-Process "$script:dir/loomwm.exe" -ArgumentList '--log' -PassThru -RedirectStandardError "$PWD/../out/err-$($script:build)-$((Get-Random)).txt"; Start-Sleep 3 }
function End-Case { Get-Process loomwm -ErrorAction SilentlyContinue | ForEach-Object { & "$script:dir/loomc.exe" quit | Out-Null }; Start-Sleep 1; Get-Process loomwm -ErrorAction SilentlyContinue | Stop-Process -Force; foreach ($p in $args) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }; Start-Sleep -Milliseconds 500 }
# Plain Win32 windows, each in its own process: they do not remember their own place as forms do.
Set-Content raw.ps1 @'
param([string]$Title)
Add-Type -Namespace R -Name W -MemberDefinition '[StructLayout(LayoutKind.Sequential)] public struct Msg { public System.IntPtr h; public uint m; public System.IntPtr w, l; public uint t; public int x, y; } [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr CreateWindowExW(uint ex, string c, string t, uint s, int x, int y, int w, int h, System.IntPtr p, System.IntPtr m, System.IntPtr i, System.IntPtr a); [DllImport("user32.dll")] public static extern int GetMessageW(out Msg m, System.IntPtr h, uint a, uint b); [DllImport("user32.dll")] public static extern System.IntPtr DispatchMessageW(ref Msg m); public static void Run() { Msg m; while (GetMessageW(out m, System.IntPtr.Zero, 0, 0) > 0) DispatchMessageW(ref m); }'
[void][R.W]::CreateWindowExW(0, 'Static', $Title, 0x10CF0000, 100, 100, 500, 400, 0, 0, 0, 0)
[R.W]::Run()
'@
function Raw($title) {
  $p = Start-Process powershell -ArgumentList '-NoProfile', '-WindowStyle', 'Hidden', '-File', (Resolve-Path raw.ps1).Path, '-Title', $title -PassThru
  foreach ($t in 1..60) { if ((W $title) -ne [IntPtr]::Zero) { break }; Start-Sleep -Milliseconds 300 }
  Start-Sleep -Milliseconds 700; $p
}
