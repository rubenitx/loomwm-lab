. ./head.ps1
$page = 'file:///' + (Resolve-Path web.html).Path.Replace('\', '/')
$ff = 'C:\ffprof'; New-Item -ItemType Directory -Force $ff | Out-Null
Set-Content "$ff\user.js" (@('browser.aboutwelcome.enabled', 'datareporting.policy.dataSubmissionEnabled', 'browser.shell.checkDefaultBrowser', 'browser.warnOnQuit', 'dom.disable_open_during_load', 'browser.tabs.warnOnClose', 'browser.download.useDownloadDir' | ForEach-Object { "user_pref(`"$_`", false);" }) + 'user_pref("browser.startup.homepage_override.mstone", "ignore");' + 'user_pref("trailhead.firstrun.didSeeAboutWelcome", true);' + 'user_pref("termsofuse.bypassNotification", true);' + 'user_pref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);' + 'user_pref("termsofuse.acceptedVersion", 99);')
$chrome = "$env:ProgramFiles\Google\Chrome\Application\chrome.exe"
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$fox = "$env:ProgramFiles\Mozilla Firefox\firefox.exe"
foreach ($e in $chrome, $edge, $fox) { "$e $((Get-Item $e).VersionInfo.ProductVersion)" }
Bench {
  foreach ($b in @{ n = 'Chrome'; exe = $chrome; p = 'chrome' }, @{ n = 'Edge'; exe = $edge; p = 'msedge' }, @{ n = 'Firefox'; exe = $fox; p = 'firefox' }) {
    $args2 = if ($b.p -eq 'firefox') { '-no-remote', '-profile', $ff, '-new-window', $page } else { "--user-data-dir=C:\prof-$($b.n)-$($script:Scale)", '--no-first-run', '--no-default-browser-check', '--disable-sync', '--new-window', $page }
    App $b.n $b.p { Start-Process $b.exe -ArgumentList $args2 } 'Loom page' -extra {
      param($h)
      Focus-Win $h
      # The keys are for the page, not for the address bar.
      $w = [Px]::Get([IntPtr]$h); Move-To ($w.X + $w.W - 120) ($w.Y + $w.Ht - 120); Press; Release; Start-Sleep -Milliseconds 500
      # A popup of the page is a window of the browser like any other: in the strip or left alone.
      Keys 'w' 2500; $pp = @(Wins $b.p | Where-Object Title -match 'Loom popup')[0]
      if ($pp) { Start-Sleep 1; $s = Seat $pp.H; $pp = [Px]::Get([IntPtr]$pp.H); Check $b.n P1 'window.open popup is in its place or where the page put it' ((-not $s) -or $s.Kind -eq 'Floating' -or (Off $s.Want $pp.At) -le 0) 'a seat filled, or left alone' "$($s.Kind) $($s.Want) vs $($pp.At) style=$('{0:x8}' -f $pp.Style) own=$($pp.Owner)"; Shut "$($b.n)-popup" $pp.H } else { "    no popup" }
      Dialog $b.n $b.p 'save dialog' $h '^s'
      Dialog $b.n $b.p 'open dialog' $h '^o'
      Belongs $b.n $b.p 'picture in picture' $h { Keys 'p' 500 } $null -nokeys
      $pip = @(Wins $b.p | Where-Object { $_.Title -match 'icture' -and ($_.Ex -band 8) })[0]
      if ($pip) { Loom workspace-next; Start-Sleep 1; $q = [Px]::Get([IntPtr]$pip.H); Check $b.n P2 'picture in picture stays over every workspace' ($q.Vis -and $q.At -eq $pip.At) $pip.At "$($q.At) vis=$($q.Vis)"; Loom workspace-previous; Start-Sleep 1; [void][Px]::PostMessageW([IntPtr]$pip.H, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 1 }
      Full $b.n $h
    } -noclose
    # Killed and opened again: the bubble that offers the pages back hangs from the window.
    if ($b.p -ne 'firefox') {
      App "$($b.n)-again" $b.p { Start-Process $b.exe -ArgumentList $args2 } 'Loom page' -noabuse -extra { param($h) Start-Sleep 2; Wins $b.p | ForEach-Object { Show-Win $_ }; Save-Shot "$($b.n)-bubble-$($script:Scale).png" }
    }
  }
}
