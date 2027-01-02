# Every page of the settings asked for, in both languages and materials, cut to the panel: to be looked at.
param([string]$Pages = 'Strip,Spaces,Island,Light,Shortcuts,Keyboard,Programs,General,About', [string]$Langs = 'es-ES,en-US', [string]$Looks = 'dark,light', [string]$More = '', [int]$W = 1920, [int]$H = 1080)
. ./certify-lib.ps1
Set-DisplayResolution -Width $W -Height $H -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'; $c = Start-Process charmap -PassThru; $n = Start-Process notepad -PassThru; $e = Start-Process explorer C:\ -PassThru; Start-Sleep 3
function Panel-Shot([string]$name) {
  $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $x = [int](($b.Width - 1072) / 2); $i = New-Object System.Drawing.Bitmap 1072, 752
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($x, 0, 0, 0, $i.Size); $i.Save("$Out\$name.png"); $g.Dispose(); $i.Dispose()
}
foreach ($lang in $Langs -split ',') { foreach ($look in $Looks -split ',') {
  Set-Culture $lang
  Start-Loom "[look]`nappearance = `"$look`"`n`n[[workspace]]`nnumber = 1`nname = `"Web`"`nicon = `"globe`"`n`n[[rule]]`napp = `"notepad.exe`"`nshare = 0.3333`n$($More -replace '\|', "`n")"
  Loom settings 1200
  foreach ($page in $Pages -split ',') {
    $p = @((State).press | Where-Object Tap -match "Show \{ 0: Page\.$page ")[0]; if (-not $p) { "no tab $page"; continue }
    Click $p.X $p.Y; Start-Sleep -Milliseconds 300; Move-To 20 ($H - 180); Start-Sleep -Milliseconds 900; Panel-Shot "$($lang.Substring(0,2))-$look-$page"
  }
  Tap 0x1B; Loom quit 1500
} }
Stop-Process $forms, $c, $n -ErrorAction SilentlyContinue
