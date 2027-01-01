# The desktop of the bench says what build it is in a corner. A piece of the same wallpaper goes over it, as part of
# the desktop itself, so that it is not in the pictures of the README.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace Lab -Name D -MemberDefinition @"
[DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(System.IntPtr v);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowW(string c, string t);
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern System.IntPtr FindWindowExW(System.IntPtr p, System.IntPtr a, string c, string t);
[DllImport("user32.dll")] public static extern System.IntPtr SetParent(System.IntPtr c, System.IntPtr p);
[DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr h, System.IntPtr a, int x, int y, int w, int h2, uint f);
[DllImport("user32.dll")] public static extern System.IntPtr SetWindowLongPtrW(System.IntPtr h, int i, System.IntPtr v);
[DllImport("user32.dll")] public static extern bool SetLayeredWindowAttributes(System.IntPtr h, uint k, byte a, uint f);
"@
[void][Lab.D]::SetProcessDpiAwarenessContext([IntPtr]-4)
$W = 1920; $H = 1080; $w = 420; $h = 130
$all = [System.Drawing.Image]::FromFile((Resolve-Path dusk.jpg).Path)
$cut = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($cut); $g.DrawImage($all, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), (New-Object System.Drawing.Rectangle ($W - $w), ($H - $h), $w, $h), 'Pixel'); $g.Dispose()
$f = New-Object System.Windows.Forms.Form; $f.FormBorderStyle = 'None'; $f.ShowInTaskbar = $false; $f.BackgroundImage = $cut; $f.BackgroundImageLayout = 'None'; $f.StartPosition = 'Manual'
$prog = [Lab.D]::FindWindowW('Progman', [NullString]::Value)
$view = [Lab.D]::FindWindowExW($prog, [IntPtr]::Zero, 'SHELLDLL_DefView', [NullString]::Value)
$host_ = $prog
$null = $f.Handle
[void][Lab.D]::SetWindowLongPtrW($f.Handle, -16, [IntPtr]0x50000000)
[void][Lab.D]::SetWindowLongPtrW($f.Handle, -20, [IntPtr]0x080800A0)
[void][Lab.D]::SetParent($f.Handle, $host_)
[void][Lab.D]::SetLayeredWindowAttributes($f.Handle, 0, 255, 2)
[void][Lab.D]::SetWindowPos($f.Handle, [IntPtr]::Zero, $W - $w, $H - $h, $w, $h, 0x50)
$f.Show(); [void][Lab.D]::SetWindowPos($f.Handle, [IntPtr]::Zero, $W - $w, $H - $h, $w, $h, 0x50)
"patch on $host_ (progman $prog, view $view)" | Out-File ../out/patch.txt
[System.Windows.Forms.Application]::Run()
