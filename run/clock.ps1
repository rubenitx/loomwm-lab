# N24: our icon beside the clock. Needs lib.ps1 as certify-lib.ps1 and scale.ps1 as clock-scale.ps1.
. ./certify-lib.ps1
. ([scriptblock]::Create((Get-Content -Raw ./clock-scale.ps1)))
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class Tr {
  [StructLayout(LayoutKind.Sequential)] struct ID { public int size; public IntPtr hwnd; public uint id; public Guid guid; }
  [DllImport("shell32.dll")] static extern int Shell_NotifyIconGetRect(ref ID id, int[] r);
  public static int[] Rect(IntPtr h) { var i = new ID(); i.size = Marshal.SizeOf(i); i.hwnd = h; i.id = 1; var r = new int[4]; return Shell_NotifyIconGetRect(ref i, r) == 0 ? r : null; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, string l, uint f, uint ms, out IntPtr r);
  public static void Themed() { IntPtr r; SendMessageTimeoutW((IntPtr)0xFFFF, 0x1A, IntPtr.Zero, "ImmersiveColorSet", 2, 2000, out r); }
  [DllImport("user32.dll")] static extern IntPtr SendMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern int GetMenuItemCount(IntPtr m);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetMenuStringW(IntPtr m, uint i, StringBuilder s, int n, uint f);
  [DllImport("user32.dll")] public static extern bool GetMenuItemRect(IntPtr h, IntPtr m, uint i, int[] r);
  public static IntPtr MenuOf(IntPtr window) { return SendMessageW(window, 0x01E1, IntPtr.Zero, IntPtr.Zero); }
  public static string[] Lines(IntPtr m) { var n = GetMenuItemCount(m); var a = new string[Math.Max(n, 0)]; for (int i = 0; i < n; i++) { var s = new StringBuilder(100); GetMenuStringW(m, (uint)i, s, 100, 0x400); a[i] = s.ToString(); } return a; }
}
"@
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Start-Sleep -Seconds 2
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
$Personalize = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
function Check($what, [bool]$ok, $got = '') { "{0} {1} {2}" -f $(if ($ok) { 'ok ' } else { 'BAD' }), $what, $got }
function Theme([int]$light) { Set-ItemProperty $Personalize SystemUsesLightTheme $light; Set-ItemProperty $Personalize AppsUseLightTheme $light; [Tr]::Themed(); Start-Sleep -Seconds 3 }
function Control { [Cert]::FindWindowW('loomwm', 'loomwm control') }
function Icon-Rect { [Tr]::Rect((Control)) }
function Promote {
  $n = 0
  Get-ChildItem 'HKCU:\Control Panel\NotifyIconSettings' -ErrorAction SilentlyContinue | Where-Object { (Get-ItemProperty $_.PSPath).ExecutablePath -like '*loomwm.exe' } | ForEach-Object { Set-ItemProperty $_.PSPath IsPromoted 1 -Type DWord; $n++ }
  "promoted $n"; Start-Sleep -Seconds 3
}
function Crop([string]$name, [int]$x, [int]$y, [int]$w, [int]$h, [int]$zoom = 1) {
  $i = New-Object System.Drawing.Bitmap $w, $h; $g = [System.Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($x, $y, 0, 0, $i.Size); $g.Dispose()
  $o = New-Object System.Drawing.Bitmap ($w * $zoom), ($h * $zoom); $g = [System.Drawing.Graphics]::FromImage($o)
  $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'; $g.DrawImage($i, 0, 0, $o.Width, $o.Height); $g.Dispose(); $o.Save("$Out\$name.png"); $i.Dispose(); $o.Dispose()
}
function Tray-Shot($name) { $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; Crop $name ($b.Width - 640) ($b.Height - 100) 640 100 2 }
function Centre { $r = Icon-Rect; if ($r) { @([int](($r[0] + $r[2]) / 2), [int](($r[1] + $r[3]) / 2)) } }
function Press-Icon { $c = Centre; if (-not $c) { 'BAD no icon to press'; return }; Click $c[0] $c[1]; Start-Sleep -Milliseconds 1200 }
function Menu-Window { $m = [Cert]::FindWindowW('#32768', [NullString]::Value); if ($m -ne $Z -and [Cert]::IsWindowVisible($m)) { $m } }
function Open-Menu { $c = Centre; Move-To $c[0] $c[1]; Start-Sleep -Milliseconds 100; Button 8; Button 0x10; Start-Sleep -Milliseconds 900 }
function Menu-Lines { $m = Menu-Window; if ($m) { ([Tr]::Lines([Tr]::MenuOf($m))) -join '|' } else { 'no menu' } }
function Menu-Click([int]$i) {
  $m = Menu-Window; if (-not $m) { 'BAD no menu to press'; return }
  $r = New-Object int[] 4; [void][Tr]::GetMenuItemRect([IntPtr]::Zero, [Tr]::MenuOf($m), $i, $r)
  Click ([int](($r[0] + $r[2]) / 2)) ([int](($r[1] + $r[3]) / 2)); Start-Sleep -Milliseconds 1200
}
function Tip-Shot($name) { Move-To 700 400; Start-Sleep -Milliseconds 600; $c = Centre; Move-To $c[0] $c[1]; Start-Sleep -Milliseconds 300; foreach ($d in 2, -2, 1, -1) { [Cert]::mouse_event(1, $d, 0, 0, $Z); Start-Sleep -Milliseconds 100 }; Start-Sleep -Seconds 2; $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; Crop $name ($b.Width - 500) ($b.Height - 140) 500 140 2; Move-To 700 400 }
function Tray-Names {
  $bar = [System.Windows.Automation.AutomationElement]::FromHandle([Cert]::FindWindowW('Shell_TrayWnd', [NullString]::Value))
  $all = $bar.FindAll('Descendants', (New-Object System.Windows.Automation.PropertyCondition ([System.Windows.Automation.AutomationElement]::ControlTypeProperty), ([System.Windows.Automation.ControlType]::Button)))
  ($all | ForEach-Object { $_.Current.Name }) -join ' / '
}
function Focused-Name { try { [System.Windows.Automation.AutomationElement]::FocusedElement.Current.Name } catch { '' } }
function To-Icon {
  Chord @(0x5B) 0x42; Start-Sleep -Milliseconds 900
  foreach ($i in 1..14) { if ((Focused-Name) -like 'loomwm*') { return "focus on icon after $($i - 1) arrows" }; Tap 0x27; Start-Sleep -Milliseconds 250 }
  "BAD the keyboard did not reach the icon; focus: $(Focused-Name)"
}

"build: $((Get-CimInstance Win32_OperatingSystem).BuildNumber)"
Theme 0
Start-Loom '[look]'
Check 'an icon from the start' ($null -ne (Icon-Rect)) (Icon-Rect)
Tray-Shot '01-before-promote'
Promote
Check 'icon rect' ($null -ne (Icon-Rect)) (Icon-Rect)
"tray: $(Tray-Names)"
Tray-Shot '02-dark'; Shot '02-dark-whole'
Tip-Shot '03-tip'
Theme 1; Tray-Shot '04-light'
Theme 0; Tray-Shot '05-dark-again'

# The press.
Press-Icon; Check 'press opens the settings' ((Open-Now) -like 'settings*') (Open-Now); "front: $(Front)"; Shot '06-open'
Press-Icon; Check 'press again closes them' ((Open-Now) -eq 'nothing') (Open-Now); Shot '07-closed'
Press-Icon; Check 'and a third opens' ((Open-Now) -like 'settings*') (Open-Now)
$c = Centre; Move-To $c[0] $c[1]; Button 2; Start-Sleep -Milliseconds 1200; Button 4; Start-Sleep -Milliseconds 1200
Check 'a slow press closes them' ((Open-Now) -eq 'nothing') (Open-Now)
Press-Icon; Move-To $c[0] $c[1]; Button 2; Start-Sleep -Milliseconds 400; Button 4; Start-Sleep -Milliseconds 1200
Check 'and one held for less' ((Open-Now) -eq 'nothing') (Open-Now)
Press-Icon; Click 600 500; Start-Sleep -Milliseconds 1200; Check 'a click elsewhere closes them' ((Open-Now) -eq 'nothing') (Open-Now)
Press-Icon; Check 'and the press after that opens' ((Open-Now) -like 'settings*') (Open-Now)
Tap 0x1B; Start-Sleep -Milliseconds 900

# The keyboard.
To-Icon; Tap 0x0D; Start-Sleep -Milliseconds 1500; Check 'Enter opens them' ((Open-Now) -like 'settings*') (Open-Now); Shot '08-enter'
Tap 0x1B; Start-Sleep -Milliseconds 900
To-Icon; Tap 0x20; Start-Sleep -Milliseconds 1500; Check 'Space opens them' ((Open-Now) -like 'settings*') (Open-Now)
Tap 0x1B; Start-Sleep -Milliseconds 900
To-Icon; Chord @(0x10) 0x79; Start-Sleep -Milliseconds 900; Check 'Shift F10 shows the menu' ($null -ne (Menu-Window)) (Menu-Lines); Tray-Shot '09-menu-keys'; Shot '09-menu-keys-whole'
Tap 0x1B; Tap 0x1B; Start-Sleep -Milliseconds 900; Check 'Esc closes the menu' ($null -eq (Menu-Window))

# The menu.
Open-Menu; Check 'right press shows the menu' ($null -ne (Menu-Window)) (Menu-Lines); Shot '10-menu-dark'
Click 600 500; Start-Sleep -Milliseconds 800; Check 'a click elsewhere closes the menu' ($null -eq (Menu-Window)) (Menu-Lines); Check 'and does nothing' ((Open-Now) -eq 'nothing') (Open-Now)
Open-Menu; Menu-Click 0; Check 'menu: settings opens them' ((Open-Now) -like 'settings*') (Open-Now); Shot '11-menu-settings'
Open-Menu; Menu-Click 0; Check 'menu: settings with them open leaves them open' ((Open-Now) -like 'settings*') (Open-Now)
Tap 0x1B; Start-Sleep -Milliseconds 900
Open-Menu; Menu-Click 1; Check 'menu: pause pauses' (((State).lines -match '^open .* paused$').Count -gt 0) (Open-Now); Tip-Shot '12-tip-paused'
Press-Icon; Check 'paused, a press opens the settings' ((Open-Now) -like 'settings*') (Open-Now); Press-Icon
Open-Menu; Check 'paused, the menu resumes' ((Menu-Lines) -match 'Resume|Reanudar') (Menu-Lines); Shot '13-menu-paused'; Menu-Click 1
Check 'menu: resume resumes' (((State).lines -match '^open .* paused$').Count -eq 0) (Open-Now)
Theme 1; Open-Menu; Shot '14-menu-light'; Tap 0x1B; Start-Sleep -Milliseconds 500; Theme 0

# Scale: the picture is made again at the size the taskbar asks for.
foreach ($pct in 150, 200, 100) { [Dpi]::Scale('\\.\DISPLAY1', $pct); Start-Sleep -Seconds 5; Check "icon at $pct" ($null -ne (Icon-Rect)) (Icon-Rect); Tray-Shot "15-scale-$pct" }

# Explorer killed and back.
$was = (Get-Process explorer).Id
Stop-Process -Name explorer -Force; Start-Sleep -Seconds 4
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer }
Start-Sleep -Seconds 8
Check 'Explorer is another' ((Get-Process explorer).Id -ne $was)
Check 'the icon is back' ($null -ne (Icon-Rect)) (Icon-Rect); Tray-Shot '16-explorer-back'; "tray: $(Tray-Names)"
Press-Icon; Check 'and answers' ((Open-Now) -like 'settings*') (Open-Now); Press-Icon

# Explorer frozen: what changes the icon waits in its thread, not in the loop.
function Timed([string]$what, [scriptblock]$do) { $w = [Diagnostics.Stopwatch]::StartNew(); & $do | Out-Null; "$what took $([int]$w.ElapsedMilliseconds) ms" }
$x = Get-Process explorer | Select-Object -First 1
[Cert]::Start(); Start-Sleep -Seconds 1; [Cert]::Forget()
[void][Cert]::NtSuspendProcess($x.Handle)
[Cert]::Doing = 'pause with Explorer frozen'
Timed 'loomc pause' { Loomc pause }; Start-Sleep -Seconds 2
Timed 'loomc state' { Loomc state }
Check 'paused while Explorer is frozen' (((State).lines -match '^open .* paused$').Count -gt 0) (Open-Now)
[Cert]::Doing = 'resume with Explorer frozen'
Timed 'loomc pause' { Loomc pause }; Start-Sleep -Seconds 2
Timed 'loomc pause' { Loomc pause }; Start-Sleep -Seconds 6
[Cert]::Stop()
[Cert]::Report('the loop with Explorer frozen'); [Cert]::Worst(6)
[void][Cert]::NtResumeProcess($x.Handle); Start-Sleep -Seconds 8
Tip-Shot '17-thawed-paused'; "tray: $(Tray-Names)"
Loom pause 1500

# The taskbar hidden by our setting.
Loom quit 2500
Check 'quit: nothing left' ((Running).Count -eq 0); Tray-Shot '18-after-quit'; $names = Tray-Names; Check 'quit: no loomwm in the tray' ($names -notmatch 'loomwm') $names
Start-Loom "[taskbar]`nstyle = `"hidden`""
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
Move-To 700 400; Start-Sleep -Seconds 2; Shot '19-hidden'; Move-To ($b.Width - 200) ($b.Height - 1); Start-Sleep -Seconds 2; Tray-Shot '20-hidden-shown'
Check 'hidden taskbar: the icon is there' ($null -ne (Icon-Rect)) (Icon-Rect)
Move-To ($b.Width - 200) ($b.Height - 1); Start-Sleep -Seconds 1; Open-Menu; Menu-Click 3
Start-Sleep -Seconds 2
Check 'menu: quit quits' ((Running).Count -eq 0); $names = Tray-Names; Check 'no loomwm in the tray' ($names -notmatch 'loomwm') $names; Tray-Shot '21-menu-quit'
Get-ChildItem $Out\err-*.txt | ForEach-Object { "--- $($_.Name)"; Get-Content $_ | Select-Object -Last 15 }
Get-ChildItem "$env:LOCALAPPDATA\loomwm" -Filter *.log -ErrorAction SilentlyContinue | ForEach-Object { "--- $($_.Name)"; Get-Content $_.FullName | Select-Object -Last 15 }
