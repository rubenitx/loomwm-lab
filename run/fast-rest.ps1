# What loomwm costs while nothing happens: each thing that could keep it awake, alone and then all at once.
# Processor time, cycles and wake-ups of each of its threads over 20 s. Probe build (build.sh without a word).
param([int]$Secs = 20)
. ./certify-lib.ps1
. ./media-page.ps1
Add-Type -Namespace F -Name U -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool QueryProcessCycleTime(System.IntPtr p, out ulong c);'
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
Stop-Process -Name ServerManager -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll()
$forms = Forms ((1..40 | ForEach-Object { "W$_" }) -join ',')
function Presses($like) { @((State).press | Where-Object { $_.Tap -like $like }) }
function Press($like) { $p = Presses $like | Select-Object -First 1; if ($p) { Click $p.X $p.Y; Start-Sleep -Milliseconds 900 } else { "NOTHING TO PRESS: $like" } }
function Threads($id) { $s = @{}; foreach ($t in Get-CimInstance Win32_PerfRawData_PerfProc_Thread -Filter "IDProcess=$id") { $s[[int]$t.IDThread] = [long]$t.ContextSwitchesPersec }; $s }
function Rest([string]$label) {
  Move-To 960 700; Start-Sleep 4
  $p = Get-Process -Id (Running)[0].ProcessId
  $t = [uint32]0; $main = [int][Cert]::GetWindowThreadProcessId([Cert]::FindWindowW('loomwm', 'loomwm control'), [ref]$t)
  $a = Threads $p.Id; $c0 = [uint64]0; [void][F.U]::QueryProcessCycleTime($p.Handle, [ref]$c0); $ms = $p.TotalProcessorTime.TotalMilliseconds
  Start-Sleep $Secs
  $p.Refresh(); $c1 = [uint64]0; [void][F.U]::QueryProcessCycleTime($p.Handle, [ref]$c1); $b = Threads $p.Id
  $wakes = @(foreach ($id in $b.Keys) { $d = $b[$id] - [long]$a[$id]; if ($d) { "$(if ($id -eq $main) { 'main' } else { $id }) +$d" } })
  "REST {0,-28} {1,6:0.0} ms of processor, {2,7:0.0} Mcycles, wakes: {3}  ({4:0.0} MB, {5} handles)" -f $label, ($p.TotalProcessorTime.TotalMilliseconds - $ms), (($c1 - $c0) / 1e6), $(if ($wakes) { $wakes -join ', ' } else { 'none' }), ($p.PrivateMemorySize64 / 1MB), $p.HandleCount
  Shot ("rest-" + ($label -replace '\W+', '-'))
}
function Put([string]$text) { Set-Content $Toml $text; Start-Sleep 2 }
$spaces = (1..9 | ForEach-Object { "[[workspace]]`nnumber = $_`nname = `"Desk $_`"`nicon = `"star`"" }) -join "`n"
Start-Loom '[look]'; Start-Sleep 6
Rest 'as it comes'
Put "[look]`ndim = 40"; Rest 'darkness'
Put "[look]`nmaterial = `"glass`""; Rest 'glass'
Put "[look]`n[island]`nhide = true"; Rest 'hidden islands'
Put "[look]`n[mouse]`ncorner = `"overview`""; Rest 'corner'
Put "[look]`n[mouse]`nfocus = true"; Rest 'focus by mouse'
Put "[look]`n[island]`nprocessor = true"; Rest 'processor ring'
Put "[look]`n[island]`nseconds = true"; Rest 'seconds'
Put "[look]`n$spaces"
foreach ($n in 2..9) { foreach ($i in 1..4) { Loom "move-to-workspace-$n" 200 } }
Rest 'nine workspaces, 40 windows'
Put '[look]'
Loom search 900; [System.Windows.Forms.SendKeys]::SendWait('25 min'); Start-Sleep 1; Tap 0x0D; Start-Sleep 2
Rest 'timer running'
Loom clock 1500; Press 'Tap.Timer*Pause*'; Tap 0x1B; Start-Sleep 1
Rest 'timer paused'
Loom clock 1500; Press 'Tap.Timer*Stop*'; Tap 0x1B; Start-Sleep 1
Loom minimize 300
Play-Page one; Start-Sleep 4; Loom workspace-2 900
Rest 'song playing'
Loom clock 1500; Rest 'panel open, song playing'; Press 'Tap.Media {*Toggle*'; Rest 'panel open, song paused'; Tap 0x1B; Start-Sleep 1
Rest 'song paused'
Loom clock 1500; Press 'Tap.Media {*Toggle*'; Tap 0x1B; Start-Sleep 1
$all = "[look]`ndim = 40`nmaterial = `"glass`"`n[mouse]`ncorner = `"overview`"`nfocus = true`n[island]`n"
Put "$all$spaces"; Rest 'all quiet ones, song playing'
Loom clock 1500; Press 'Tap.Media {*Toggle*'; Tap 0x1B; Start-Sleep 1
Rest 'all quiet ones, song paused'
Put "${all}hide = true`n$spaces"; Rest 'all quiet ones, hidden'
Loom search 900; [System.Windows.Forms.SendKeys]::SendWait('25 min'); Start-Sleep 1; Tap 0x0D; Start-Sleep 2
Put "${all}processor = true`nseconds = true`n$spaces"; Rest 'all, with what runs'
Loom quit 2000
Stop-Process $forms; Stop-Process -Name msedge -Force -ErrorAction SilentlyContinue
