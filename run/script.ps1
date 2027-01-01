# Java programs: Swing's frames, dialogs, popups and splash, with JDKs that know and do not know about scales.
. ./lib.ps1
. ./mouse.ps1
. ./scale.ps1
. ./prog.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
& "$env:JAVA_HOME_8_X64\bin\javac.exe" -d . Sw.java
function Tell($c) { Set-Content sw.cmd $c; Start-Sleep -Milliseconds 300 }
$jdks = @{ 'J8' = $env:JAVA_HOME_8_X64; 'J17' = $env:JAVA_HOME_17_X64; 'J21' = $env:JAVA_HOME_21_X64 }
foreach ($pct in 100, 125) {
  Set-Scale $pct
  Start-Process notepad; Start-Sleep -Seconds 2
  Start-Wm
  foreach ($v in $(if ($pct -eq 100) { 'J8', 'J17' } else { 'J8', 'J21' })) {
    $java = "$($jdks[$v])\bin\javaw.exe"
    $a = Arrive 'javaw' { Start-Process $java -ArgumentList '-cp', '.', 'Sw', 'sw.cmd' } 'Swing - Main'
    P1 $v $a; Save-Shot "java-$v-$pct-a.png"
    if (-not $a) { continue }
    $h = $a.H
    Check $v P2 'splash left no trace' (@(Seats).Count -eq 2) '2 seats' (Layout)
    Belongs $v javaw 'modal dialog' $h { Tell 'dialog' } $null
    $d = @(Wins javaw | Where-Object Title -eq 'Modal dialog')[0]
    if ($d) { Save-Shot "java-$v-$pct-b.png"; Belongs $v javaw 'option pane over the modal' $d.H { Tell 'option' } { [System.Windows.Forms.SendKeys]::SendWait('{ESC}') }; Tell 'close'; Start-Sleep -Milliseconds 600 }
    Belongs $v javaw 'modeless dialog' $h { Tell 'modeless' } $null
    $d = @(Wins javaw | Where-Object Title -eq 'Modeless dialog')[0]
    if ($d) { $o0 = [Px]::Get([IntPtr]$h); Loom move-left; Start-Sleep -Milliseconds 1500; $o1 = [Px]::Get([IntPtr]$h); $d1 = [Px]::Get([IntPtr]$d.H)
      Check $v P2 'modeless dialog goes along with its frame' ([math]::Abs(($d1.X - $o1.X) - ($d.X - $o0.X)) -le 2) "offset $($d.X - $o0.X)" "offset $($d1.X - $o1.X), dialog $($d1.At)"
      Loom move-right; Start-Sleep -Milliseconds 1500; Tell 'close'; Start-Sleep -Milliseconds 600 }
    Belongs $v javaw 'ownerless dialog' $h { Tell 'ownerless' } { Tell 'close' }
    Belongs $v javaw 'file chooser' $h { Tell 'chooser' } { [System.Windows.Forms.SendKeys]::SendWait('{ESC}') }
    Belongs $v javaw 'heavyweight popup menu' $h { Tell 'menu' } { Tell 'menuoff' } -nokeys
    Belongs $v javaw 'tooltip' $h { Tell 'tooltip'; Start-Sleep -Milliseconds 400; $xy = (Get-Content sw.pos) -split ' '; $k = if ([Px]::Get([IntPtr]$h).Dpi -eq 96) { $pct / 100 } else { 1 }; $bx = [int](([int]$xy[0]) * $k); $by = [int](([int]$xy[1]) * $k); Glide ($bx + 200) ($by + 200) ($bx + 25) ($by + 12); Move-To ($bx + 30) ($by + 12); "    button at $bx,$by" } { Move-To 5 500 } -nokeys
    Belongs $v javaw 'undecorated frame' $h { Tell 'undecorated' } { Tell 'undecoratedoff' }
    Tell 'pack'; Home $v 'packs again' $h
    Tell 'max'; Home $v 'maximises itself' $h
    Tell 'normal'; Home $v 'restores itself' $h
    Tell 'center'; Home $v 'centres itself later' $h
    Tell 'move'; Home $v 'moves and resizes itself later' $h
    Tell 'full'; Start-Sleep -Seconds 2; $w = [Px]::Get([IntPtr]$h); Check $v P4 'full screen takes the monitor' ($w.W -ge 1920 -and $w.Ht -ge 1079) '1920x1080' "$($w.At) $((Seat $h).Kind) style=$('{0:x8}' -f $w.Style)"
    Tell 'unfull'; Home $v 'back from full screen' $h
    Abuse $v $h
    Tell 'recreate'; Start-Sleep -Seconds 2
    $new = @(Wins javaw | Where-Object { $_.Title -eq 'Swing - Main' })[0]
    if ($new) { $h = $new.H; Home $v 'hides and shows again' $h; Check $v P3 'one seat after that' (@(Seats | Where-Object Title -eq 'Swing - Main').Count -eq 1) 1 (Layout) } else { Check $v P4 'shows again' $false 'visible' 'gone' }
    Focus-Win $h; Tell 'nag'; Start-Sleep -Seconds 4; Home $v 'a program that insists on its place' $h; Tell 'nagoff'; Start-Sleep -Milliseconds 500; Loom float; Start-Sleep -Milliseconds 1200; Home $v 'back into the strip' $h
    Focus-Win $h; Tell 'hide'; Start-Sleep -Seconds 2
    Check $v P3 'hidden frame leaves no hole' (@(Seats | Where-Object Title -eq 'Swing - Main').Count -eq 0) 'no seat for the hidden one' (Layout)
    Tell 'back'; Start-Sleep -Seconds 1; Home $v 'frame comes back' $h
    $b = Arrive 'javaw' { Tell 'second' } 'Second'
    P1 "$v-second" $b; if ($b) { Shut "$v-second" $b.H }
    Shut $v $h
    Get-Process javaw -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 1
    $a = Arrive 'javaw' { Start-Process $java -ArgumentList '-cp', '.', 'Sw', 'sw.cmd', 'min' } 'Swing - Main'
    if ($a) { Start-Sleep -Seconds 1; $w = [Px]::Get([IntPtr]$a.H); $s = Seat $a.H; "    min: $($w.At) dpi=$($w.Dpi) seat=$($s.Want) all=$(Layout)"
      Check $v P1 'a minimum size is honoured and its column is that wide' ((Off $s.Want $w.At) -le 0) $s.Want $w.At; Calm $v P4 'with a minimum size' $a.H; Save-Shot "java-$v-$pct-c.png"; Shut "$v-min" $a.H }
    Get-Process javaw -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 1
  }
  Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
  Stop-Wm; Get-Content "../out/err-$pct.txt" | Where-Object { $_ -notmatch '^command' } | Select-Object -First 10
}
Summary
