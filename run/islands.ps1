# N5: glass, the size of the islands, hiding them, the clock and the processor, and their page.
param([string]$Part = 'main')
. ./certify-lib.ps1
function Work { "$((State).lines | Where-Object { $_ -match '^monitor ' } | ForEach-Object { $_ -replace '^monitor ', '' })" }
function Put([string]$Text, [int]$ms = 1800) { Set-Content $Toml $Text; Start-Sleep -Milliseconds $ms }
function Top([string]$Name) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object System.Drawing.Bitmap $b.Width, 110
  $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$Out\$Name.png"); $g.Dispose(); $i.Dispose()
}
function Mem { $p = Get-Process -Id (Running)[0].ProcessId; "{0:0.0} MB working, {1:0.0} MB private, {2} handles" -f ($p.WorkingSet64/1MB), ($p.PrivateMemorySize64/1MB), $p.HandleCount }
function Cpu([int]$secs = 10) { $id = (Running)[0].ProcessId; $a = (Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds $secs; "{0:0} ms of processor in {1} s" -f ((Get-Process -Id $id).TotalProcessorTime.TotalMilliseconds - $a), $secs }
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2'
Start-Loom '[look]'
"--- as it comes"; Work; Top a-usual; Shot a-usual-all
"--- sizes"
Put "[island]`nsize = 1.2`n"; Work; Top b-large; Shot b-large-all
Put "[island]`nsize = 1.6`n"; Work; Top b-huge
Put "[island]`nsize = 0.85`n"; Work; Top b-small
"--- clock and processor"
Put "[island]`nseconds = true`nprocessor = true`nhours = `"24`"`n" 4500; Top c-24; Start-Sleep -Seconds 3; Top c-24-later
Put "[island]`nseconds = false`nprocessor = true`nhours = `"12`"`n" 2500; Top c-12
Put "[island]`nseconds = true`nprocessor = true`n" 2500; Top c-auto
"seconds and processor, at rest: $(Cpu 10)"
Put "[island]`n" 2500
"usual, at rest: $(Cpu 10)"
"--- hidden"
Put "[island]`nhide = true`n" 400; Top d-going; Start-Sleep -Seconds 4; Work; Top d-gone; Shot d-gone-all
Move-To 700 0; Start-Sleep -Milliseconds 900; Top d-pointed
Move-To 700 20; Start-Sleep -Milliseconds 700; Top d-still
Move-To 700 500; Start-Sleep -Milliseconds 1500; Top d-left
Down 0x12; Start-Sleep -Milliseconds 1500; Top d-held; Up 0x12; Start-Sleep -Milliseconds 1500; Top d-letgo
Loom workspace-2 500; Top d-workspace; Start-Sleep -Seconds 3; Top d-workspace-after
Loom workspace-1 3000
Loom search 900; Top d-search; Shot d-search-all; Tap 0x1B; Start-Sleep -Seconds 2; Top d-search-after
"hidden, at rest: $(Cpu 10)"
Put "[island]`nhide = true`nseconds = true`nprocessor = true`n" 4000
"hidden with seconds and processor, at rest: $(Cpu 10)"
Put "[island]`n" 2500; Work; Top d-back
"--- glass, which this machine cannot show"
Put "[look]`nmaterial = `"glass`"`n" 2000; Top e-glass
Put "[look]`nmaterial = `"glass`"`nappearance = `"light`"`n" 2000; Top e-glass-light
Put "[look]`n"
"--- the page"
Loom settings 900; [void](By-Mouse "Tap.Show { 0: Page.Island }"); Start-Sleep -Seconds 1; Shot f-page
Move-To 960 500; foreach ($i in 1..6) { Wheel -120 }; Start-Sleep -Milliseconds 700; Shot f-page-foot
foreach ($i in 1..12) { Wheel 120 }; Start-Sleep -Milliseconds 700
"large by mouse: $(By-Mouse 'Tap.Put { path: "island.size", raw: "1.2" }')"; Start-Sleep -Seconds 1; Shot f-page-large
"hide by mouse: $(By-Mouse 'Tap.Put { path: "island.hide", raw: "true" }')"; Start-Sleep -Seconds 1; Shot f-page-hide
"glass by keys: $(By-Keys 'Tap.Put { path: "look.material", raw: "\"glass\"" }')"; Start-Sleep -Seconds 1; Shot f-page-glass
"porcelain: $(By-Mouse 'Tap.Put { path: "look.appearance", raw: "\"light\"" }')"; Start-Sleep -Seconds 1; Shot f-page-light
"seconds: $(By-Mouse 'Tap.Put { path: "island.seconds", raw: "true" }')"; "processor: $(By-Mouse 'Tap.Put { path: "island.processor", raw: "true" }')"; Start-Sleep -Seconds 2; Shot f-page-clock
Get-Content $Toml
Tap 0x1B; Start-Sleep -Seconds 2; Work; Shot f-closed
"--- memory: 200 changes of each"
Put "[look]`n" 2500; "before: $(Mem)"
foreach ($i in 1..200) {
  $a = $i % 2
  Set-Content $Toml "[look]`nmaterial = `"$(@('solid','glass')[$a])`"`n[island]`nsize = $(@('1.0','1.2')[$a])`nhide = $(@('false','true')[$a])`nseconds = $(@('false','true')[$a])`nprocessor = $(@('false','true')[$a])`nhours = `"$(@('auto','12')[$a])`"`n"
  Start-Sleep -Milliseconds 220
}
Put "[look]`n" 6000; "after: $(Mem)"; Work; Top g-after
foreach ($i in 1..200) {
  Set-Content $Toml "[island]`nsize = $(@('1.0','0.85')[$i % 2])`n"; Start-Sleep -Milliseconds 120
}
Put "[look]`n" 6000; "after 200 more: $(Mem)"; Work
Get-ChildItem "$Out\err-*.txt" | ForEach-Object { Get-Content $_ | Select-String -Pattern 'panic|trap|error' | Select-Object -First 5 }
