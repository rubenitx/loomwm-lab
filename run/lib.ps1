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
