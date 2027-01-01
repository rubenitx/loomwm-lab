$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace Lab -Name Native -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(System.IntPtr v);'
[void][Lab.Native]::SetProcessDpiAwarenessContext([System.IntPtr]-4)
function Save-Shot([string]$Name) {
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Left, $b.Top, 0, 0, $bmp.Size)
  $bmp.Save((Join-Path (Resolve-Path ../out) $Name), [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
}
function Show-Usage($p, $label) {
  $p.Refresh()
  "{0}: private={1:n1} MB ws={2:n1} MB threads={3} handles={4} cpu={5:n0} ms" -f $label, ($p.PrivateMemorySize64/1MB), ($p.WorkingSet64/1MB), $p.Threads.Count, $p.HandleCount, $p.TotalProcessorTime.TotalMilliseconds
}
function Record-Region([int]$X, [int]$Y, [int]$W, [int]$H, [int]$Ms, [string]$Name) {
  $frames = New-Object System.Collections.ArrayList
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt $Ms) {
    $bmp = New-Object System.Drawing.Bitmap $W, $H
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($X, $Y, 0, 0, $bmp.Size); $g.Dispose()
    [void]$frames.Add(@($sw.ElapsedMilliseconds, $bmp))
  }
  $i = 0
  foreach ($f in $frames) { $f[1].Save((Join-Path (Resolve-Path ../out) ("{0}-{1:d3}-{2:d5}.png" -f $Name, $i, $f[0])), [System.Drawing.Imaging.ImageFormat]::Png); $f[1].Dispose(); $i++ }
  "recorded $i frames in $Ms ms"
}
Add-Type -Namespace Lab -Name U -MemberDefinition @"
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowW(string c, string t);
[DllImport("user32.dll")] public static extern bool PostMessageW(System.IntPtr h, uint m, System.IntPtr w, System.IntPtr l);
[DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow();
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowTextW(System.IntPtr h, System.Text.StringBuilder s, int n);
"@
$Commands = @('focus-left','focus-right','focus-up','focus-down','move-left','move-right','move-up','move-down','focus-first','focus-last','workspace-next','workspace-previous','workspace-back','monitor-next','move-to-monitor-next','stack','unstack','width-next','width-previous','wider','narrower','taller','shorter','wide','fullscreen','center','even-out','mosaic','float','pocket','close','overview','search','settings','welcome','pause','reload','quit') + (1..9 | % { "workspace-$_" }) + (1..9 | % { "move-to-workspace-$_" })
function Loom([string]$Name) {
  $h = [Lab.U]::FindWindowW('loomwm', 'loomwm control')
  $i = [array]::IndexOf($Commands, $Name)
  if ($Name -eq 'dump') { [void][Lab.U]::PostMessageW($h, 0x8003, [IntPtr]::Zero, [IntPtr]::Zero) }
  elseif ($h -eq [IntPtr]::Zero -or $i -lt 0) { "cannot send $Name (window $h index $i)" }
  else { [void][Lab.U]::PostMessageW($h, 0x8002, [IntPtr]$i, [IntPtr]::Zero) }
}
function Front { $s = New-Object System.Text.StringBuilder 200; [void][Lab.U]::GetWindowTextW([Lab.U]::GetForegroundWindow(), $s, 200); "front: $s" }
