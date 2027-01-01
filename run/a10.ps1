. ./common.ps1
foreach ($b in 'base', 'new') {
  "--- $b A10 floated by hand, another one in the pocket, the rules change"
  Begin-Case $b; $f = Forms; Start-Loom; C focus-first; C focus-right; C focus-right; C pocket; C focus-first; C float; Start-Sleep 1
  function Kinds { (@(State | Where-Object { $_ -match 'Floating|shown=false' } | ForEach-Object { ($_ -replace '.*\| ') + $(if ($_ -match 'Floating') { ':float' }) + $(if ($_ -match 'shown=false') { ':away' }) }) | Sort-Object) -join ' ' }
  $was = Kinds
  Set-Content "$env:APPDATA\loomwm\settings.toml" "[look]`n[[rule]]`napp = `"mspaint.exe`"`nfloating = true"; Start-Sleep 3
  Check 'both stay as they were' ($was -match ':float' -and (Kinds) -eq $was) "$was -> $(Kinds)"; "  $was"; End-Case $f
}
