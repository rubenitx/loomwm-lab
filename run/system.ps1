. ./head.ps1
Bench {
  App 'EventViewer' 'mmc' { Start-Process eventvwr.msc } 'Event Viewer' -extra { param($h) Start-Sleep 4; Dialog EventViewer mmc 'about box' $h '%ha' }
  App 'TaskManager' 'Taskmgr' { Start-Process taskmgr } 'Task Manager'
  App 'Regedit' 'regedit' { Start-Process regedit -ArgumentList '-m' } 'Registry' -extra { param($h) Dialog Regedit regedit 'find dialog' $h '^f' }
  App 'ControlPanel' 'explorer' { Start-Process control } 'Control Panel' -noabuse
  App 'Paint' 'mspaint' { Start-Process mspaint } 'Paint' -patience 15000 -extra { param($h) Dialog Paint mspaint 'open dialog' $h '^o' }
  App 'Calculator' 'ApplicationFrameHost' { Start-Process calc } 'Calculator'
  App 'SystemSettings' 'ApplicationFrameHost' { Start-Process ms-settings: } 'Settings'
  App 'Explorer' 'explorer' { Start-Process explorer C:\Windows } 'Windows' -extra { param($h) Start-Sleep 2; Dialog Explorer explorer 'properties' $h '%{ENTER}' }
}
