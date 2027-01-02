# N6: the order of a floating window and the strip, with the darkness and without it.
. ./certify-lib.ps1
Set-DisplayResolution -Width 1920 -Height 1080 -Force 2>&1 | Out-Null
(New-Object -ComObject Shell.Application).MinimizeAll()
Add-Type -Namespace Z -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern System.IntPtr GetTopWindow(System.IntPtr h); [DllImport("user32.dll")] public static extern System.IntPtr GetWindow(System.IntPtr h, uint c);'
function Order { $h = [Z.W]::GetTopWindow([IntPtr]::Zero); $o = @(); while ($h -ne [IntPtr]::Zero) { $t = [Cert]::Title($h); if ($t -match '^(D\d|loomwm dark|loomwm light)$' -and [Cert]::IsWindowVisible($h)) { $o += $t }; $h = [Z.W]::GetWindow($h, 2) }; $o -join ' > ' }
$forms = Forms 'D1,D2,D3'
foreach ($dim in 0, 45) {
  Start-Loom "[look]`ndim = $dim"
  Start-Sleep 4; Loom focus-first 900; Loom focus-right; Loom float 1500; "dim $dim float in hand: $(Order)"
  Loom focus-left 1500; "dim $dim focus left:    $(Order)"; Shot "order-$dim-left"
  Loom focus-right 1500; "dim $dim focus right:   $(Order)"
  Loom focus-left 1500; "dim $dim left again:    $(Order)"; Start-Sleep 3; "dim $dim 3 s later:     $(Order)"
  Click 300 500; Start-Sleep 2; "dim $dim clicked:       $(Order)"
  Loom float 500; Loom quit 2000
}
Stop-Process $forms
