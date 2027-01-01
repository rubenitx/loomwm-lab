# The search (and the other islands) open while another program shows a window and it goes: what is open,
# who has the keyboard and whether two Esc leave nothing of ours.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms 'C1,C2,C3'
Start-Loom
function Look([string]$w) { "  {0,-28} open={1} front={2} '{3}'" -f $w, (Open-Now), [Cert]::Class([Cert]::GetForegroundWindow()), (Front) }
$stuck = 0
foreach ($i in 1..4) {
  foreach ($s in 'search', 'settings', 'clock', 'overview') {
    "$s #$i"
    Loom $s 900; Look 'opened'
    $extra = Forms 'Doomed'; Start-Sleep -Milliseconds 500; Look 'a window appears'
    Stop-Process $extra -ErrorAction SilentlyContinue; Start-Sleep 1; Look 'and goes'
    Tap 0x1B; Start-Sleep -Milliseconds 700; Tap 0x1B; Start-Sleep -Milliseconds 700; Look 'after two Esc'
    if ((Open-Now) -notmatch '^nothing') { $stuck++; Loom $s 900; Look 'its command again'; if ((Open-Now) -notmatch '^nothing') { Loom quit 1500; Start-Loom } }
    $extra = Forms 'Doomed'; Start-Sleep 1
    Loom $s 900; Look 'opened over it'; Stop-Process $extra -ErrorAction SilentlyContinue; Start-Sleep 1; Look 'it dies behind'
    Tap 0x1B; Start-Sleep -Milliseconds 700; Tap 0x1B; Start-Sleep -Milliseconds 700; Look 'after two Esc'
    if ((Open-Now) -notmatch '^nothing') { $stuck++; Loom $s 900; if ((Open-Now) -notmatch '^nothing') { Loom quit 1500; Start-Loom } }
  }
}
"stuck: $stuck"
Loom quit 1500; Stop-Process $forms
