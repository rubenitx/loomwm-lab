. ./stagehands.ps1
. ./scale.ps1
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class R {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int l, t, r, b; }
  [StructLayout(LayoutKind.Sequential)] public struct GUI { public int size; public int flags; public IntPtr a, f, c, m, o, s; public RECT caret; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] static extern bool GetGUIThreadInfo(uint t, ref GUI g);
  public static bool Tall() { RECT r; GetWindowRect(FindWindowW("loomwm", "loomwm"), out r); return r.b - r.t > 300; }
  public static int Menu() { var g = new GUI(); g.size = Marshal.SizeOf(g); GetGUIThreadInfo(GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero), ref g); return g.flags & 4; }
}
"@
$ALT = 0xA4; $CTRL = 0xA2; $SHIFT = 0xA0; $RIGHT = 0x27; $LEFT = 0x25
function Tap($vk) { Down $vk; Up $vk }
# Holds the key and says whether the island grew, then lets go.
function Hold($label, $ms = 1100) { Down $ALT; Start-Sleep -Milliseconds $ms; $a = [R]::Tall(); Up $ALT; Start-Sleep -Milliseconds 1100; "{0}: grown={1} after={2} {3}" -f $label, $a, [R]::Tall(), (Front) }
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 2
Set-Culture es-ES
Set-WinUserLanguageList es-ES -Force -ErrorAction SilentlyContinue
$names = "`n[taskbar]`nstyle = `"hidden`"`n[[workspace]]`nnumber = 1`nname = `"Web`"`n[[workspace]]`nnumber = 2`nname = `"Term`""
Settings "[look]`nappearance = `"dark`"$names"
$p = Start-Process ./loomwm.exe -ArgumentList '--log' -PassThru -RedirectStandardError ../out/err.txt; Start-Sleep -Seconds 4
Open-Desk
Loom focus-first; Start-Sleep -Milliseconds 1500; Move-To 1500 1078
'--- appear and fold'
Save-Shot a00-rest.png
Front
Down $ALT; Record-Region 360 0 1200 380 1300 open; "grown={0} {1}" -f [R]::Tall(), (Front); Save-Shot es125-obsidian.png
Up $ALT; Record-Region 360 0 1200 380 700 fold; Start-Sleep -Milliseconds 500; "after: grown={0} {1}" -f [R]::Tall(), (Front); Save-Shot a01-after.png
'--- when it does not count'
Hold 'quick 400 ms' 400
Down $ALT; Start-Sleep -Milliseconds 200; Tap $RIGHT; Start-Sleep -Milliseconds 900; "shortcut quickly, key still held: grown={0} {1}" -f [R]::Tall(), (Front); Up $ALT; Start-Sleep -Milliseconds 800
Down $ALT; Start-Sleep -Milliseconds 300; Press; Release; Start-Sleep -Milliseconds 900; "click while held: grown={0}" -f [R]::Tall(); Up $ALT; Start-Sleep -Milliseconds 800
Down $ALT; Start-Sleep -Milliseconds 300; Wheel 0; Start-Sleep -Milliseconds 900; "wheel while held: grown={0}" -f [R]::Tall(); Up $ALT; Start-Sleep -Milliseconds 800
Press; Down $ALT; Start-Sleep -Milliseconds 1100; "button down before: grown={0}" -f [R]::Tall(); Up $ALT; Release; Start-Sleep -Milliseconds 800
Down $SHIFT; Down $ALT; Start-Sleep -Milliseconds 1100; "shift first: grown={0}" -f [R]::Tall(); Up $ALT; Up $SHIFT; Start-Sleep -Milliseconds 800
Hold 'held again'
'--- open, then something else'
Down $ALT; Start-Sleep -Milliseconds 1100; "grown={0} {1}" -f [R]::Tall(), (Front); Tap $RIGHT; Start-Sleep -Milliseconds 1200; "alt+right with it open: grown={0} {1}" -f [R]::Tall(), (Front); Up $ALT; Start-Sleep -Milliseconds 800
Down $ALT; Start-Sleep -Milliseconds 1100; Tap $LEFT; Start-Sleep -Milliseconds 300; Up $ALT; Start-Sleep -Milliseconds 900; "alt+left with it open: {0}" -f (Front)
Down $ALT; Start-Sleep -Milliseconds 1100; "grown={0} {1}" -f [R]::Tall(), (Front); Tap 0x09; Start-Sleep -Milliseconds 200; Up $ALT; Start-Sleep -Milliseconds 1200; "alt+tab with it open: grown={0} {1}" -f [R]::Tall(), (Front)
Down $ALT; Start-Sleep -Milliseconds 1100; Press; Release; Start-Sleep -Milliseconds 1100; "click with it open: grown={0} {1}" -f [R]::Tall(), (Front); Up $ALT; Start-Sleep -Milliseconds 800
'--- Notepad: focus, menu, typing, Ctrl+C'
$n = Start-Process notepad -PassThru; Start-Sleep -Seconds 3; Move-To 1500 1078
Front
Set-Clipboard 'nothing'
foreach ($c in [byte[]][char[]]'HOLA MUNDO') { Tap $c }
Down $SHIFT; Tap 0x41; Up $SHIFT; Start-Sleep -Milliseconds 900; "after typing: grown={0}" -f [R]::Tall()
Down $ALT; Start-Sleep -Milliseconds 1200; "held over Notepad: grown={0} menu={1} {2}" -f [R]::Tall(), [R]::Menu(), (Front); Save-Shot a02-notepad.png; Up $ALT; Start-Sleep -Milliseconds 600; "let go: menu={0}" -f [R]::Menu()
Down $ALT; foreach ($i in 1..30) { Start-Sleep -Milliseconds 40; Down $ALT }; "held with repeats: grown={0} menu={1}" -f [R]::Tall(), [R]::Menu(); Up $ALT; Start-Sleep -Milliseconds 600; "let go after repeats: menu={0}" -f [R]::Menu(); if ([R]::Menu()) { Tap 0x1B; Tap 0x1B }
Down $CTRL; Tap 0x41; Tap 0x43; Up $CTRL; Start-Sleep -Milliseconds 400; "ctrl+a ctrl+c: clipboard='{0}'" -f (Get-Clipboard)
'--- control: paused, the same holds open the menu'
Loom pause; Start-Sleep -Milliseconds 900; Down $ALT; foreach ($i in 1..30) { Start-Sleep -Milliseconds 40; Down $ALT }; "paused: grown={0}" -f [R]::Tall(); Up $ALT; Start-Sleep -Milliseconds 600; "paused, let go: menu={0}" -f [R]::Menu(); Tap 0x1B; Tap 0x1B; Loom pause; Start-Sleep -Milliseconds 900
Stop-Process -Id $n.Id -Force; Start-Sleep -Seconds 1
'--- not over these'
Hold 'before'
Loom fullscreen; Start-Sleep -Milliseconds 1500; Down $ALT; Start-Sleep -Milliseconds 1200; Save-Shot n01-fullscreen.png; "full screen: grown={0}" -f [R]::Tall(); Up $ALT; Start-Sleep -Milliseconds 500; Loom fullscreen; Start-Sleep -Milliseconds 1200
Loom overview; Start-Sleep -Milliseconds 1500; Down $ALT; Start-Sleep -Milliseconds 1200; Save-Shot n02-overview.png; Up $ALT; Start-Sleep -Milliseconds 500; Loom overview; Start-Sleep -Milliseconds 1200
Loom search; Start-Sleep -Milliseconds 1200; Down $ALT; Start-Sleep -Milliseconds 1200; Save-Shot n03-search.png; Up $ALT; Start-Sleep -Milliseconds 300; Tap 0x1B; Start-Sleep -Milliseconds 900
Loom welcome; Start-Sleep -Milliseconds 2600; Down $ALT; Start-Sleep -Milliseconds 1200; Save-Shot n04-welcome.png; Up $ALT; Start-Sleep -Milliseconds 300; Tap 0x1B; Start-Sleep -Milliseconds 1200
Hold 'after them all'
'--- settings row'
Loom settings; Start-Sleep -Milliseconds 1700; foreach ($i in 1..3) { Tap $RIGHT; Start-Sleep -Milliseconds 900 }; Save-Shot es125-settings.png; Tap 0x1B; Start-Sleep -Milliseconds 900
'--- off in the file'
Settings "[keys]`nremind = false`n[look]`nappearance = `"dark`"$names"; Start-Sleep -Seconds 2; Hold 'remind = false'
'--- porcelain'
Settings "[look]`nappearance = `"light`"$names"; Start-Sleep -Seconds 2; Down $ALT; Start-Sleep -Milliseconds 1500; Save-Shot es125-porcelain.png; Up $ALT; Start-Sleep -Milliseconds 900
Loom settings; Start-Sleep -Milliseconds 1700; foreach ($i in 1..3) { Tap $RIGHT; Start-Sleep -Milliseconds 900 }; Save-Shot es125-porcelain-settings.png; Tap 0x1B; Start-Sleep -Milliseconds 900
'--- ctrl+alt'
Settings "[keys]`nmod = `"ctrl+alt`"`n[look]`nappearance = `"dark`"$names"; Start-Sleep -Seconds 2
Hold 'ctrl+alt: alt alone'
Down $CTRL; Down $ALT; Start-Sleep -Milliseconds 1200; "ctrl+alt: grown={0}" -f [R]::Tall(); Save-Shot es125-ctrlalt.png; Up $ALT; Up $CTRL; Start-Sleep -Milliseconds 1100; "after: grown={0}" -f [R]::Tall()
'--- scales'
Settings "[look]`nappearance = `"dark`"$names"; Start-Sleep -Seconds 2
foreach ($s in 100, 150, 200) { [Dpi]::Scale('\\.\DISPLAY1', $s); Start-Sleep -Seconds 4; Move-To 1500 1078; Down $ALT; Start-Sleep -Milliseconds 1500; Save-Shot "es$s-obsidian.png"; "scale $s grown={0}" -f [R]::Tall(); Up $ALT; Start-Sleep -Milliseconds 900 }
[Dpi]::Scale('\\.\DISPLAY1', 125); Start-Sleep -Seconds 4
'--- at rest and 200 times'
Start-Sleep -Seconds 5; Show-Usage $p 'before rest'; Start-Sleep -Seconds 20; Show-Usage $p 'after 20 s at rest'
function Times($n) { foreach ($i in 1..$n) { Down $ALT; Start-Sleep -Milliseconds 800; Up $ALT; Start-Sleep -Milliseconds 350 } }
Times 20; Start-Sleep -Seconds 3; Show-Usage $p 'after 20 times'
Times 90; Start-Sleep -Seconds 3; Show-Usage $p 'after 110 times'
Times 90; Start-Sleep -Seconds 3; Show-Usage $p 'after 200 times'
Start-Sleep -Seconds 20; Show-Usage $p 'after 20 s more at rest'
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"
'--- English'
Set-Culture en-GB; Set-WinUserLanguageList en-US -Force -ErrorAction SilentlyContinue
$p = Start-Process ./loomwm.exe -PassThru; Start-Sleep -Seconds 5; Move-To 1500 1078; Down $ALT; Start-Sleep -Milliseconds 1500; Save-Shot en125-obsidian.png; Up $ALT; Start-Sleep -Milliseconds 900
Loom quit; $p.WaitForExit(6000) | Out-Null; "exit: $($p.ExitCode)"; Get-Content ../out/err.txt | Where-Object { $_ -notmatch '^command' } | Select-Object -First 8
