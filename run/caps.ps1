# Whether a remapped Caps Lock acts at once: from the file alone, and from the switch in the settings.
. ./certify-lib.ps1
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
function Held([string]$w) { Start-Sleep -Milliseconds 300; Down 0x14; Start-Sleep -Milliseconds 300; $a = @(0x14, 0xA2, 0x1B, 0x11 | Where-Object { [Cert]::GetAsyncKeyState($_) -band 0x8000 }); Up 0x14; "{0,-34} held: {1} front={2} open={3}" -f $w, ($a -join ' '), (Front), (Open-Now) }
Start-Loom "[input]`nremap = { capslock = `"ctrl`" }"
Held 'from the file'
Loom settings 900; Held 'with the settings open'; Tap 0x1B; Start-Sleep 1
Set-Content $Toml '[look]'; Start-Sleep 1; Held 'taken out of the file'
Set-Content $Toml "[input]`nremap = { capslock = `"ctrl`" }"; Start-Sleep 1; Held 'put back in the file'
Set-Content $Toml '[look]'; Start-Sleep 1
Loom settings 900; $p = (State).press | Where-Object Tap -match 'Show.*Keyboard' | Select-Object -First 1; Click $p.X $p.Y; Start-Sleep 1
$p = (State).press | Where-Object Tap -eq 'Tap.Remap { from: 20, to: 162 }' | Select-Object -First 1; Click $p.X $p.Y; Start-Sleep 1
Held 'switched on in the settings'
Tap 0x1B; Start-Sleep 1; Held 'and once they are closed'
# The wheel turned round, on our own list.
Set-Content $Toml "[input]`nnatural_scroll = true"; Start-Sleep 1
Loom settings 900; $p = (State).press | Where-Object Tap -match 'Show.*Shortcuts' | Select-Object -First 1; Click $p.X $p.Y; Start-Sleep 1
Move-To 960 600; foreach ($i in 1..3) { Wheel -120 }; Start-Sleep 1
"natural wheel down over our list from the top: $((State).hand -replace '.*(scroll [\d.]+).*', '$1') (turned round it stays at 0)"
Tap 0x1B; Start-Sleep 1
Set-Content $Toml "[input]`ndouble_tap = { ctrl = `"search`" }`nremap = { capslock = `"ctrl`" }"; Start-Sleep 1
function Twice([int]$vk) { Tap $vk 40; Start-Sleep -Milliseconds 60; Tap $vk 40; Start-Sleep -Milliseconds 900; Open-Now }
"double tap of ctrl: $(Twice 0xA2), again: $(Twice 0xA2)"
"double tap of the caps that is ctrl: $(Twice 0x14), again: $(Twice 0x14)"
Loom quit 1500; Stop-Process $forms
Get-Content "$Out\err-*.txt" | Select-Object -Last 20
