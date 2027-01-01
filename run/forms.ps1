param([int]$N = 5)
Add-Type -AssemblyName System.Windows.Forms
$all = foreach ($i in 1..$N) { $f = New-Object System.Windows.Forms.Form; $f.Text = "W$i"; $f.Size = New-Object System.Drawing.Size 700, 500; $f.StartPosition = 'Manual'; $f.Location = New-Object System.Drawing.Point (60 * $i), (60 * $i); $f.Show(); $f }
$d = New-Object System.Windows.Forms.Form; $d.Text = 'Dialog of W1'; $d.Size = New-Object System.Drawing.Size 300, 200; $d.StartPosition = 'Manual'; $d.Location = New-Object System.Drawing.Point 200, 200
$t = New-Object System.Windows.Forms.Timer; $t.Interval = 200
$t.Add_Tick({ if ((Test-Path dialog.txt) -and -not $d.Visible) { $r = $all[0].Bounds; $d.Location = New-Object System.Drawing.Point ($r.X + 100), ($r.Y + 100); $d.Show($all[0]) } })
$t.Start()
[System.Windows.Forms.Application]::Run($all[0])
