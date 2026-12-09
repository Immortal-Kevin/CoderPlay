$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$engine=(Get-Item .tools/*win64.exe).FullName
$job=Start-Process $engine -ArgumentList '--headless --path src --audio-driver Dummy --log-file ../.tools/soak.log --script ../tests/soak.gd -- integration' -WindowStyle Hidden -PassThru
$job.Id | Set-Content .tools/soak.pid
Write-Output "30 minute soak PID $($job.Id)"
