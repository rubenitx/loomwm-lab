# The programs this desk is really used with: VS Code (what Cursor is made of) and WezTerm, portable.
$ProgressPreference = 'SilentlyContinue'
function Get-Code {
  $z = "$env:TEMP\code.zip"; curl.exe -sL 'https://update.code.visualstudio.com/latest/win32-x64-archive/stable' -o $z
  tar.exe -xf $z -C (New-Item -ItemType Directory -Force 'C:\code').FullName
  New-Item -ItemType Directory -Force 'C:\code\data\user-data\User', 'C:\code\data\extensions' | Out-Null
  Copy-Item blood-ext 'C:\code\data\extensions\anomalyco.blood-0.1.0' -Recurse -Force
  Set-Content 'C:\code\data\user-data\User\settings.json' '{ "workbench.startupEditor": "none", "workbench.colorTheme": "Default Dark Modern", "telemetry.telemetryLevel": "off", "update.mode": "none", "security.workspace.trust.enabled": false, "window.commandCenter": false, "workbench.layoutControl.enabled": false, "chat.commandCenter.enabled": false, "chat.disableAIFeatures": true, "workbench.secondarySideBar.defaultVisibility": "hidden", "editor.fontFamily": "Cascadia Mono", "editor.fontSize": 14, "editor.minimap.enabled": false, "extensions.ignoreRecommendations": true, "workbench.tips.enabled": false }'
}
function Get-Wez {
  $z = "$env:TEMP\wez.zip"; curl.exe -sL 'https://github.com/wezterm/wezterm/releases/download/20240203-110809-5046fc22/WezTerm-windows-20240203-110809-5046fc22.zip' -o $z
  tar.exe -xf $z -C (New-Item -ItemType Directory -Force 'C:\wez').FullName
  $script:wez = (Get-ChildItem C:\wez -Recurse -Filter wezterm-gui.exe | Select-Object -First 1).FullName
  Set-Content "$env:USERPROFILE\.wezterm.lua" "return { front_end = 'WebGpu', webgpu_force_fallback_adapter = true, webgpu_power_preference = 'LowPower', font_size = 12, hide_tab_bar_if_only_one_tab = true, window_decorations = 'RESIZE', default_prog = { 'powershell.exe', '-NoLogo' }, check_for_updates = false }"
}
