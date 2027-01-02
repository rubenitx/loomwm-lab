# Q2: pictures of every page and every island, to be looked at one by one. Each combination is
# "language,tone,width,height,scale"; tone glass is porcelain of glass. Needs the probe build, lib.ps1 as
# certify-lib.ps1, media-page.ps1 and the bench's scale.ps1.
param([string]$Combos = 'es,dark,1920,1080,100')
. ./certify-lib.ps1
. ./media-page.ps1
. ./scale.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll()
$Screen = [System.Windows.Forms.Screen]::PrimaryScreen.DeviceName
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\loomwm", "$env:APPDATA\loomwm" | Out-Null
function Close-All { foreach ($i in 1..3) { if ((Open-Now) -notmatch '^nothing') { Tap 0x1B; Start-Sleep -Milliseconds 700 } } }
function Tap-Of([string]$like) { @((State).press | Where-Object { $_.Tap -match $like })[0] }
function Press([string]$like) { $p = Tap-Of $like; if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900; $true } else { $false } }
function Say([string]$t) { [System.Windows.Forms.SendKeys]::SendWait([regex]::Replace($t, '[+^%~(){}\[\]]', '{$0}')); Start-Sleep -Milliseconds 900 }
function Ask([string]$t) { Close-All; Loom search 800; Say $t }
$pages = 'Strip','Spaces','Island','Light','Shortcuts','Keyboard','Programs','General','About'
$forms = Forms 'Presupuesto del taller,Correo,Notas de la casa'
Play-Page one
foreach ($combo in $Combos.Split(';')) {
  $lang, $tone, $w, $h, $pc = $combo.Split(',')
  $tag = "$lang-$tone-$h-$pc"; "=== $tag"
  Set-Culture $(if ($lang -eq 'es') { 'es-ES' } else { 'en-US' })
  Set-DisplayResolution -Width ([int]$w) -Height ([int]$h) -Force 2>&1 | Out-Null; Start-Sleep 2
  [Dpi]::Scale($Screen, [int]$pc); Start-Sleep 4
  $cx = [int]($w / 2); $cy = [int]($h / 2)
  $appearance = if ($tone -eq 'dark') { 'dark' } else { 'light' }; $material = if ($tone -eq 'glass') { 'glass' } else { 'solid' }
  Set-Content "$env:LOCALAPPDATA\loomwm\timer.txt" "$([long]([DateTime]::UtcNow.ToFileTimeUtc() / 10000) + 3000000) 3600000 0 pasta" -Encoding ASCII
  Set-Content $Toml -Encoding UTF8 @"
[look]
appearance = "$appearance"
material = "$material"
dim = 0

[island]
seconds = true
processor = true

[[workspace]]
number = 1
name = "Trabajo de cada dia"
icon = "briefcase"

[[workspace]]
number = 2
name = "Web"
icon = "globe"

[[workspace]]
number = 3
name = "Music"

[[open]]
keys = "mod+shift+n"
what = "notepad.exe"
name = "Notepad"

[[open]]
keys = "mod+shift+g"
what = "https://github.com/rubenitx/loomwm"
name = "github.com"

[[open]]
keys = "mod+shift+e"
what = "C:\\Windows"
name = "Windows"

[[rule]]
app = "notepad.exe"
space = 2
"@
  Start-Process "$Bin\loomwm.exe" -ArgumentList '--log' -RedirectStandardError "$Out\err-$tag.txt" -WorkingDirectory $Bin
  Start-Sleep 5; Move-To $cx $cy; Start-Sleep 1
  Shot "$tag-00-desk"
  Loom focus-right 900; Loom move-to-workspace-2 900; Loom workspace-1 1200
  $at = Tap-Of 'Window\('; if ($at) { Move-To $at.X $at.Y; Start-Sleep -Milliseconds 900; Shot "$tag-01-peek" }
  $cover = @((State).press | Where-Object { $_.Tap -like '*Status*' } | Sort-Object W)[0]
  if ($cover) { Move-To $cover.X $cover.Y; Start-Sleep -Milliseconds 1200; Shot "$tag-02-media-open" }
  Move-To $cx $cy; Start-Sleep 1
  Loom clock 1600; Shot "$tag-03-panel"; Close-All
  Loom search 1200; Shot "$tag-04-search"; Close-All
  Ask 'no'; Shot "$tag-05-search-programs"
  Ask $(if ($lang -eq 'es') { '123456789*987654321' } else { '20% of 350' }); Shot "$tag-06-sum"
  Ask $(if ($lang -eq 'es') { '5 km en millas' } else { '72 f' }); Shot "$tag-07-unit"
  Ask $(if ($lang -eq 'es') { 'temporizador 25 la comida de los domingos en casa de la abuela' } else { 'timer 5 pasta' }); Shot "$tag-08-timer"
  Ask $(if ($lang -eq 'es') { 'apagar' } else { 'shut down' }); Tap 0x0D; Start-Sleep 1; Shot "$tag-09-ask"
  Ask 'github.com'; Shot "$tag-10-address"
  Ask $(if ($lang -eq 'es') { 'un texto muy largo que no se parece a nada de lo que hay en este ordenador ni de lejos' } else { 'a very long text that looks like nothing on this computer at all, not even close' }); Shot "$tag-11-web"
  Close-All
  Loom overview 2000; Shot "$tag-12-overview"; Close-All; Start-Sleep 1
  Loom workspace-4 900; Shot "$tag-13-empty"; Loom workspace-1 900
  Down 0xA4; Start-Sleep -Milliseconds 1600; Shot "$tag-14-reminder"; Up 0xA4; Start-Sleep 1
  Chord @(0x12, 0x10) 0x59; Start-Sleep -Milliseconds 700; Shot "$tag-15-message"; Start-Sleep 2
  Loom settings 1500
  $n = 20
  foreach ($p in $pages) {
    if (-not (Press "Page\.$p\b")) { "no tab $p"; continue }
    Move-To 3 ($h - 60); Start-Sleep -Milliseconds 900; Shot "$tag-$n-$p"
    # The foot of what scrolls.
    if ((State).hand -match 'scroll \d+ of ([1-9]\d*)') {
      "$p scrolls $($Matches[1])"; Move-To $cx ([int]($h * 0.6)); foreach ($i in 1..30) { Wheel -120 }; Start-Sleep 1; Shot "$tag-$n-$p-foot"; foreach ($i in 1..30) { Wheel 120 }; Start-Sleep -Milliseconds 700
    }
    $n++
  }
  if (Press 'Page\.Light\b') { if (Press 'Tap\.Hues') { Move-To 3 ($h - 60); Start-Sleep 1; Shot "$tag-30-hues" } }
  if (Press 'Page\.Shortcuts\b') {
    $add = @((State).press | Where-Object { $_.Tap -match 'Pick|Add|Yours' })[0]
    if ($add) { Click $add.X $add.Y; Start-Sleep 2; Move-To 3 ($h - 60); Shot "$tag-31-add" } else { "no add: $(((State).press.Tap | Select-Object -Unique) -join '; ')" }
  }
  Close-All
  Loom welcome 2000
  foreach ($step in 0..9) {
    if ((Open-Now) -notmatch '^welcome') { break }
    Move-To 3 ($h - 60); Start-Sleep -Milliseconds 900; Shot "$tag-40-welcome-$step"
    if (-not (Press 'Tap\.Next \{ 0: 1 \}')) { break }
  }
  Close-All
  Loom quit 2500
}
[Dpi]::Scale($Screen, 100)
Stop-Process $forms -ErrorAction SilentlyContinue
Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String -Pattern 'panic|trap|error' | Select-Object -First 5 }
"looks done"
