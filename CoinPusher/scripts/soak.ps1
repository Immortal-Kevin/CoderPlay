Set-Location "$PSScriptRoot/.."
$engine=(Get-Item .tools/*win64.exe).FullName
$p=Start-Process $engine -ArgumentList '--headless --path src --audio-driver Dummy --log-file ../.tools/soak.log --script ../tests/soak.gd -- integration' -WindowStyle Hidden -PassThru
$p.Id | Set-Content .tools/soak.pid
Write-Output "Soak PID $($p.Id)"
