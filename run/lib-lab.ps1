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
# Adds virtual monitors: Add-Monitors '1920x1080','2560x1440'
function Add-Monitors([string[]]$Sizes, [int]$Count = 0) {
  if (-not $Count) { $Count = $Sizes.Count }
  $ProgressPreference = 'SilentlyContinue'
  $t = Join-Path $env:TEMP 'vdd'; New-Item -ItemType Directory -Force $t, C:\VirtualDisplayDriver | Out-Null
  Invoke-WebRequest 'https://github.com/VirtualDrivers/Virtual-Display-Driver/releases/download/26.12.3/VirtualDisplayDriver-x64.Driver.Only.zip' -OutFile "$t\v.zip"
  Invoke-WebRequest 'https://github.com/nefarius/nefcon/releases/download/v1.21.1/nefcon_v1.21.1.zip' -OutFile "$t\n.zip"
  Expand-Archive "$t\v.zip" "$t\v" -Force; Expand-Archive "$t\n.zip" "$t\n" -Force
  $res = ($Sizes | ForEach-Object { $w, $h = $_ -split 'x'; "<resolution><width>$w</width><height>$h</height><refresh_rate>60</refresh_rate></resolution>" }) -join ''
  $xml = "<?xml version='1.0' encoding='utf-8'?><vdd_settings><monitors><count>$Count</count></monitors><gpu><friendlyname>default</friendlyname></gpu><global><g_refresh_rate>60</g_refresh_rate></global><resolutions>$res</resolutions></vdd_settings>"
  Set-Content C:\VirtualDisplayDriver\vdd_settings.xml $xml
  $inf = Get-ChildItem "$t\v" -Recurse -Filter *.inf | Select-Object -First 1
  $cat = Get-ChildItem "$t\v" -Recurse -Filter *.cat | Select-Object -First 1
  $sig = Get-AuthenticodeSignature $cat.FullName
  if ($sig.SignerCertificate) { $c = "$t\v.cer"; [IO.File]::WriteAllBytes($c, $sig.SignerCertificate.RawData); certutil -addstore -f TrustedPublisher $c | Out-Null; certutil -addstore -f Root $c | Out-Null }
  $nef = Get-ChildItem "$t\n" -Recurse -Filter nefconw.exe | Where-Object FullName -match 'x64' | Select-Object -First 1
  if (-not $nef) { $nef = Get-ChildItem "$t\n" -Recurse -Filter nefconc.exe | Where-Object FullName -match 'x64' | Select-Object -First 1 }
  & $nef.FullName --create-device-node --class-name Display --class-guid '4D36E968-E325-11CE-BFC1-08002BE10318' --hardware-id 'Root\MttVDD' 2>&1 | Out-Host
  & $nef.FullName --install-driver --inf-path $inf.FullName 2>&1 | Out-Host
  Start-Sleep -Seconds 4
  DisplaySwitch.exe /extend; Start-Sleep -Seconds 3
}
function Show-Screens { [System.Windows.Forms.Screen]::AllScreens | ForEach-Object { "screen $($_.DeviceName) $($_.Bounds) primary=$($_.Primary)" } }
