# What a change of the settings file and a restart of Explorer cost the main loop, step by step (timed build).
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms ((1..8 | ForEach-Object { "W$_" }) -join ',')
Start-Loom '[look]'; Start-Sleep 5
$files = @{
  'nothing new' = "[look]`n# a"
  'gap' = "[layout]`ngap = 30"
  'glass' = "[look]`nmaterial = `"glass`""
  'size' = "[island]`nsize = 1.2"
  'hide' = "[island]`nhide = true"
  'taskbar hidden' = "[taskbar]`nstyle = `"hidden`""
  'remap' = "[input]`nremap = { capslock = `"ctrl`" }"
  'shortcuts' = "[shortcuts]`n`"mod+j`" = `"focus-left`""
  'rule' = "[[rule]]`napp = `"notepad.exe`"`nignore = true"
  'dim' = "[look]`ndim = 40"
  'light' = "[look]`nappearance = `"light`""
}
foreach ($i in 1..4) {
  foreach ($k in $files.Keys) {
    Add-Content "$Out\acts.txt" "$i $k"
    [Cert]::Start(); [Cert]::Forget()
    Set-Content $Toml $files[$k]; Start-Sleep -Milliseconds 1500
    [Cert]::Stop(); [Cert]::Report("to $k")
    [Cert]::Start(); [Cert]::Forget()
    Set-Content $Toml '[look]'; Start-Sleep -Milliseconds 1500
    [Cert]::Stop(); [Cert]::Report("from $k")
  }
}
foreach ($i in 1..3) {
  [Cert]::Forget(); [Cert]::Start()
  Stop-Process -Name explorer -Force; Start-Sleep 4; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer }; Start-Sleep 8
  [Cert]::Stop(); [Cert]::Report("explorer again"); [Cert]::Worst(6)
}
Loom quit 2000
Stop-Process $forms
Get-Content "$Out\err-*.txt" | Where-Object { $_ -match 'SLOW|PART' } | Group-Object { $_ -replace '\d+ ms', '' -replace ' \|.*$', '' } | Sort-Object Count -Descending | ForEach-Object { "$($_.Count) x $($_.Name) :: $(($_.Group | ForEach-Object { if ($_ -match '(\d+) ms') { [int]$Matches[1] } } | Sort-Object) -join ' ')" }
