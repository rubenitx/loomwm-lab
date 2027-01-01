. ./lib.ps1
. ./mouse.ps1
$W = 1920; $H = 1080
Set-DisplayResolution -Width $W -Height $H -Force 2>&1 | Out-Null
Set-WinUserLanguageList en-US -Force -ErrorAction SilentlyContinue
$k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; New-Item -Force $k | Out-Null
Set-ItemProperty $k AppsUseLightTheme 0 -Type DWord; Set-ItemProperty $k SystemUsesLightTheme 0 -Type DWord
Add-Type -Namespace Lab -Name P -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfoW(uint a, uint b, string s, uint f); [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr SendMessageTimeoutW(System.IntPtr h, uint m, System.IntPtr w, string l, uint f, uint t, out System.IntPtr r); [DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int c);'
[void][Lab.P]::SystemParametersInfoW(20, 0, (Resolve-Path dusk.jpg).Path, 3)
$r = [IntPtr]::Zero; [void][Lab.P]::SendMessageTimeoutW([IntPtr]0xffff, 0x1A, [IntPtr]::Zero, 'ImmersiveColorSet', 2, 2000, [ref]$r)
# the desktop without icons or the watermark of the build
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' HideIcons 1 -Type DWord
Set-ItemProperty 'HKCU:\Control Panel\Desktop' PaintDesktopVersion 0 -Type DWord
Stop-Process -Name explorer -Force; Start-Sleep -Seconds 4; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer; Start-Sleep -Seconds 4 }
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$flags = '--no-first-run', '--no-default-browser-check', '--disable-features=msEdgeOnRampFRE,msEdgeSidebarV2', '--force-dark-mode', '--hide-crash-restore-bubble'
Start-Process $edge ($flags + '--new-window' + ('file:///' + (Resolve-Path notes.html).Path.Replace('\\', '/'))); Start-Sleep -Seconds 7
Start-Process $edge ($flags + '--new-window' + 'https://blood-lang.org/'); Start-Sleep -Seconds 5
Set-Content hello.ps1 @'
$Host.UI.RawUI.WindowTitle = 'loomwm'
$e = [char]27
Write-Host "$e[38;2;255;200;115m  loomwm$e[0m  $e[90m0.2.0$e[0m`n"
foreach ($l in @(@('core', 'the strip, pure arithmetic'), @('win', 'Windows, called from Blood'), @('glass', 'springs, light and layout'), @('app', 'islands and stage'), @('cli', 'loomc'))) { Write-Host ("  $e[38;2;139;178;255m{0,-8}$e[0m {1}" -f $l[0], $l[1]) }
Write-Host "`n$e[90m  PS ~/loomwm>$e[0m " -NoNewline; Start-Sleep 600
'@
Start-Process wt.exe -ArgumentList "-w new pwsh -NoLogo -NoProfile -File `"$((Resolve-Path hello.ps1).Path)`""; Start-Sleep -Seconds 4
Start-Process explorer C:\Windows; Start-Sleep -Seconds 2; Start-Process mspaint; Start-Sleep -Seconds 3
New-Item -ItemType Directory -Force "$env:APPDATA\loomwm" | Out-Null
$motion = if (Test-Path slow.txt) { '2.0' } else { '1.0' }
Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`nappearance = `"dark`"`nmotion = $motion`n[taskbar]`nstyle = `"hidden`""
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt
Start-Sleep -Seconds 4
