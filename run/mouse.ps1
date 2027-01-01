Add-Type -Namespace Lab -Name M -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, int d, System.IntPtr e); [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint f, System.IntPtr e);'
function Move-To($x, $y) { [void][Lab.M]::SetCursorPos($x, $y); [Lab.M]::mouse_event(1, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 25 }
function Glide($x0, $y0, $x1, $y1, $n = 14) { foreach ($i in 1..$n) { Move-To ([int]($x0 + ($x1 - $x0) * $i / $n)) ([int]($y0 + ($y1 - $y0) * $i / $n)) } }
function Press { [Lab.M]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 40 }
function Release { [Lab.M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 40 }
function Wheel($d) { [Lab.M]::mouse_event(0x800, 0, 0, $d, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Down($vk) { [Lab.M]::keybd_event($vk, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
function Up($vk) { [Lab.M]::keybd_event($vk, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
