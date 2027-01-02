# The new logo as a person sees it: the welcome coming in, dark and light, its last page, the head of the settings,
# About, the icon of the program, and what the program weighs before and after.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
function Record-Region([int]$X, [int]$Y, [int]$W, [int]$H, [int]$Ms, [string]$Name) {
  $frames = New-Object System.Collections.ArrayList; $sw = [System.Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt $Ms) {
    $bmp = New-Object System.Drawing.Bitmap $W, $H; $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($X, $Y, 0, 0, $bmp.Size); $g.Dispose()
    [void]$frames.Add(@($sw.ElapsedMilliseconds, $bmp))
  }
  $i = 0
  foreach ($f in $frames) { $f[1].Save(("$Out\{0}-{1:d3}-{2:d5}.png" -f $Name, $i, $f[0])); $f[1].Dispose(); $i++ }
  "recorded $Name $i frames"
}
function Press-Like([string]$re, [int]$wait = 1500) {
  $p = (State).press | Where-Object { $_.Tap -match $re } | Select-Object -First 1
  if (-not $p) { "nothing to press like $re"; return }
  Click $p.X $p.Y; Move-To 5 600; Start-Sleep -Milliseconds $wait
}
function Open-Welcome($name) {
  Start-Process "$Bin\loomc.exe" -ArgumentList 'welcome' -WindowStyle Hidden
  Record-Region 360 0 1200 800 2200 "$name-in"
  Start-Sleep -Milliseconds 1200; Shot "$name-rest"
}
foreach ($theme in 'dark', 'light') {
  Start-Loom "[look]`nappearance = `"$theme`""
  Open-Welcome "welcome-$theme"
  if ($theme -eq 'dark') {
    for ($i = 0; $i -lt 14 -and (Open-Now) -notmatch 'Done'; $i++) { [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep -Milliseconds 1200 }
    "open: $(Open-Now)"; Start-Sleep -Seconds 1; Shot 'welcome-done'
  }
  Loom settings 2000; Shot "settings-$theme"
  $p = (State).press | Where-Object { $_.Tap -match 'About' } | Select-Object -First 1
  if ($p) { Move-To $p.X $p.Y; Start-Sleep -Milliseconds 300; Button 2; Button 4; Record-Region 360 0 1200 800 1600 "about-$theme-in"; Move-To 5 600; Start-Sleep -Seconds 2; Shot "about-$theme" } else { "no About to press" }
  Loom quit 1500
}
Start-Loom "[look]`nappearance = `"dark`"`nmotion = 0"
Open-Welcome 'welcome-still'; Loom quit 1500

foreach ($exe in 'old', 'loomwm', 'old', 'loomwm') {
  if ($exe -eq 'old') { Copy-Item loomwm.exe new.exe -Force; Copy-Item old.exe loomwm.exe -Force }
  Start-Loom "[look]`nappearance = `"dark`""
  Loom welcome 5000
  $p = Get-Process -Id (Running)[0].ProcessId
  "$exe welcome: private={0:n1} MB ws={1:n1} MB" -f ($p.PrivateMemorySize64/1MB), ($p.WorkingSet64/1MB)
  $a = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 5; $p.Refresh()
  "$exe cpu in 5 s of the welcome at rest: {0:n0} ms" -f ($p.TotalProcessorTime.TotalMilliseconds - $a)
  Loom quit 1500
  if ($exe -eq 'old') { Copy-Item new.exe loomwm.exe -Force }
}

# The icon the program carries, as Windows takes it out of the exe at each size, on a dark and on a light ground.
Add-Type -Namespace Lab -Name Icons -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern uint PrivateExtractIconsW(string f, int i, int cx, int cy, System.IntPtr[] h, uint[] id, uint n, uint flags);'
$sizes = 16, 20, 24, 32, 40, 48, 256
$sheet = New-Object System.Drawing.Bitmap 560, 680; $g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(32, 32, 32)); $g.FillRectangle([System.Drawing.Brushes]::WhiteSmoke, 0, 340, 560, 340)
foreach ($top in 0, 340) {
  $x = 10
  foreach ($s in $sizes) {
    $h = New-Object System.IntPtr[] 1; $id = New-Object uint32[] 1
    [void][Lab.Icons]::PrivateExtractIconsW("$Bin\loomwm.exe", 0, $s, $s, $h, $id, 1, 0)
    $icon = [System.Drawing.Icon]::FromHandle($h[0])
    if ($s -eq 256) { $g.DrawIcon($icon, (New-Object System.Drawing.Rectangle 150, ($top + 10), 256, 256)) }
    else { $g.DrawIcon($icon, (New-Object System.Drawing.Rectangle $x, ($top + 280), $s, $s)); $x += $s + 10 }
  }
}
$g.Dispose(); $sheet.Save("$Out\icons.png")
$form = New-Object System.Windows.Forms.Form
$form.Text = 'loomwm'; $form.Icon = New-Object System.Drawing.Icon "$Bin\loomwm.ico"; $form.Width = 400; $form.Height = 240
$form.Show(); $form.Activate()
for ($i = 0; $i -lt 40; $i++) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
Shot 'taskbar'; $form.Close()
