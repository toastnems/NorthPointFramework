$taskName = "toastfm-bot"
$nodePath = "C:\Program Files\nodejs\node.exe"
$scriptPath = "C:\Users\irunr\Documents\GitHub\Sports-betting-\toastfm_bot\index.js"
$workDir = "C:\Users\irunr\Documents\GitHub\Sports-betting-\toastfm_bot"

$action = New-ScheduledTaskAction -Execute $nodePath -Argument "`"$scriptPath`"" -WorkingDirectory $workDir
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Force

Write-Host "Scheduled task '$taskName' created. Bot will start automatically on boot."
