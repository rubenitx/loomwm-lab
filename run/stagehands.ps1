# The desk of the pictures: a page, some code, a terminal, a site and a folder, at dusk.
. ./lib.ps1
. ./mouse.ps1
. ./tools.ps1
$W = 1920; $H = 1080
Set-DisplayResolution -Width $W -Height $H -Force 2>&1 | Out-Null
Set-WinUserLanguageList en-US -Force -ErrorAction SilentlyContinue; Set-Culture en-GB
Get-Code
$ff = { $ProgressPreference = 'SilentlyContinue'; curl.exe -sL 'https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip' -o "$env:TEMP\ff.zip"; tar.exe -xf "$env:TEMP\ff.zip" -C (New-Item -ItemType Directory -Force 'C:\ff').FullName; (Get-ChildItem C:\ff -Recurse -Filter ffmpeg.exe | Select-Object -First 1).FullName }
$ffmpeg = & $ff
$k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; New-Item -Force $k | Out-Null
Set-ItemProperty $k AppsUseLightTheme 0 -Type DWord; Set-ItemProperty $k SystemUsesLightTheme 0 -Type DWord
Add-Type -Namespace Lab -Name P -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfoW(uint a, uint b, string s, uint f); [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr SendMessageTimeoutW(System.IntPtr h, uint m, System.IntPtr w, string l, uint f, uint t, out System.IntPtr r);'
[void][Lab.P]::SystemParametersInfoW(20, 0, (Resolve-Path dusk.jpg).Path, 3)
$r = [IntPtr]::Zero; [void][Lab.P]::SendMessageTimeoutW([IntPtr]0xffff, 0x1A, [IntPtr]::Zero, 'ImmersiveColorSet', 2, 2000, [ref]$r)
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' HideIcons 1 -Type DWord
# Nor is the number of the build that Windows writes on the wallpaper of a bench.
Set-ItemProperty 'HKCU:\Control Panel\Desktop' PaintDesktopVersion 0 -Type DWord
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
Stop-Process -Name explorer -Force; Start-Sleep -Seconds 4; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer; Start-Sleep -Seconds 4 }
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
# "Test Mode" and the like are written by the layer of the icons, over the wallpaper: without that layer the
# wallpaper is clean, in the pictures and in what loomwm takes of it.
Add-Type -Namespace Lab -Name D -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowExW(System.IntPtr p, System.IntPtr a, string c, System.IntPtr t);'
$hosts = @([Lab.D]::FindWindowExW([IntPtr]::Zero, [IntPtr]::Zero, 'Progman', [IntPtr]::Zero))
$w = [IntPtr]::Zero; while (($w = [Lab.D]::FindWindowExW([IntPtr]::Zero, $w, 'WorkerW', [IntPtr]::Zero)) -ne [IntPtr]::Zero) { $hosts += $w }
function Unsign { foreach ($h in $hosts) { $v = [Lab.D]::FindWindowExW($h, [IntPtr]::Zero, 'SHELLDLL_DefView', [IntPtr]::Zero); if ($v -ne [IntPtr]::Zero) { [void][Lab.H]::ShowWindow($v, 0); "layer of the icons hidden" } } }
# The terminal the machine itself works in is not part of the picture.
Add-Type -Namespace Lab -Name H -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c);'
Get-Process WindowsTerminal -ErrorAction SilentlyContinue | ForEach-Object { [void][Lab.H]::ShowWindow($_.MainWindowHandle, 0) }
Unsign
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$flags = '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE,msEdgeSidebarV2', '--force-dark-mode', '--hide-crash-restore-bubble'
Set-Content hello.ps1 @'
$Host.UI.RawUI.WindowTitle = 'loomwm'
$e = [char]27
Write-Host "`n$e[38;2;255;200;115m  loomwm$e[0m  $e[90m0.4.0$e[0m`n"
foreach ($l in @(@('core', 'the strip, pure arithmetic'), @('win', 'Windows, called from Blood'), @('glass', 'springs, light and layout'), @('app', 'islands and stage'), @('cli', 'loomc'))) { Write-Host ("  $e[38;2;139;178;255m{0,-8}$e[0m {1}" -f $l[0], $l[1]) }
Write-Host "`n$e[90m  PS ~\loomwm>$e[0m " -NoNewline; Start-Sleep 900
'@
$folder = 'C:\loom'; foreach ($d in 'app', 'assets', 'cli', 'core', 'glass', 'tools', 'win') { New-Item -ItemType Directory -Force "$folder\$d" | Out-Null }; Copy-Item strip.blood.txt "$folder\core\strip.blood"; foreach ($f in 'LICENSE-APACHE', 'LICENSE-MIT', 'README.md', 'workspace.blood') { Set-Content "$folder\$f" 'x' }
function Settings($text) { Set-Content "$env:APPDATA\loomwm\settings.toml" $text }
function Open-Desk {
  # One after another, so that the strip has them in this order.
  Start-Process $edge ($flags + '--new-window' + ('file:///' + (Resolve-Path notes.html).Path.Replace('\', '/'))); Start-Sleep -Seconds 8
  Start-Process C:\code\Code.exe -ArgumentList $folder, "$folder\core\strip.blood"; Start-Sleep -Seconds 13
  Start-Process wt.exe -ArgumentList "-w new pwsh -NoLogo -NoProfile -File `"$((Resolve-Path hello.ps1).Path)`""; Start-Sleep -Seconds 5
  Start-Process $edge ($flags + '--new-window' + 'https://blood-lang.org/'); Start-Sleep -Seconds 7
  Start-Process explorer $folder; Start-Sleep -Seconds 4
}
