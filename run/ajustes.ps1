# Quita de los ajustes de loomwm las reglas de «no tocar este programa» que se trajeron de GlazeWM, para que esos
# programas tengan su sitio como los demás. Deja al lado una copia de como estaban: settings.toml.antes
$toml = "$env:APPDATA\loomwm\settings.toml"
if (-not (Test-Path $toml)) { return }
$text = [IO.File]::ReadAllText($toml)
$new = $text
foreach ($n in 'stackshot', 'logioptionsplus', 'forticlient', 'fortitray', 'vncviewer', 'winvnc', 'snippingtool', 'autohotkey', 'zebar.exe', 'TaskManagerWindow') {
  $new = [regex]::Replace($new, '(?m)^\[\[rule\]\]\r?\n(?:app|class) = "' + [regex]::Escape($n) + '"\r?\nignore = true\r?\n(?:\r?\n)?', '', 'IgnoreCase')
}
if ($new -eq $text) { return }
Copy-Item $toml "$toml.antes" -Force
[IO.File]::WriteAllText($toml, $new, (New-Object Text.UTF8Encoding $false))
'  Stackshot y los otros programas que estaban aparte ya tienen su sitio. Copia de antes: settings.toml.antes'
