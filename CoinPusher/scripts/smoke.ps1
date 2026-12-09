$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$root=(Get-Location).Path
$session=Join-Path "$root/.tools" ("smoke-"+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $session | Out-Null
$qa=[guid]::NewGuid().ToString('N')
$save=Join-Path $env:APPDATA "CoinPusher/qa-$qa"
if(Test-Path -LiteralPath $save){throw 'Existing profile detected. Run on a fresh Windows test account.'}
$setup=Start-Process "$root/dist/CoinPusher-1.0.1-Setup.exe" -WorkingDirectory $session -ArgumentList '/verify' -WindowStyle Hidden -PassThru -Wait
if($setup.ExitCode -ne 0){throw 'Install failed'}
$shortcut=(New-Object -ComObject WScript.Shell).CreateShortcut("$session/CoinPusher.lnk")
if($shortcut.TargetPath -ne (Join-Path $session 'install-test\CoinPusher.exe')){throw 'Invalid shortcut target'}
Write-Output 'Shortcut target verified'
Expand-Archive "$root/dist/CoinPusher-1.0.1-win64.zip" "$session/portable"
foreach($type in 'portable','install-test'){
 $dir="$session/$type"
 $files=Get-ChildItem $dir -File -Recurse
 foreach($f in $files){
  $relative=[IO.Path]::GetRelativePath($dir,$f.FullName)
  if((Get-FileHash $f.FullName).Hash -ne (Get-FileHash "$root/dist/CoinPusher/$relative").Hash){throw "Hash error $relative"}
 }
 if($files.Count -ne (Get-ChildItem "$root/dist/CoinPusher" -File -Recurse).Count){throw 'Missing files'}
 $log="$session/$type.log"
 $binary=if($type -eq "portable"){"$dir/CoinPusher.exe"}else{$shortcut.TargetPath}
 $p=Start-Process $binary -Environment @{COINPUSHER_QA_ID=$qa} -ArgumentList "--log-file $log" -WorkingDirectory $dir -PassThru -WindowStyle Hidden
 Start-Sleep -Seconds 5
 $p.Refresh()
 if($p.HasExited){throw "Startup failed $log"}
 $ram=$p.WorkingSet64
 if(!$p.CloseMainWindow()){throw "Close failed $log"}
 if(!$p.WaitForExit(15000)){throw "Timeout $log"}
 if($p.ExitCode -ne 0 -or (Select-String $log -Pattern 'ERROR|SCRIPT ERROR')){throw "Release error $log"}
 $snaps=Get-ChildItem -LiteralPath $save -Filter '*.cps'
 if(!$snaps){throw 'No save'}
 Write-Output "$type exit=$($p.ExitCode) files=$($files.Count) bytes=$(($files|Measure-Object Length -Sum).Sum) ram=$ram snapshots=$($snaps.Count) sizes=$(($snaps | ForEach-Object Length) -join ',')"
 Get-Content $log | Select-Object -First 3
}
if((Resolve-Path -LiteralPath $save).Path -ne (Join-Path $env:APPDATA "CoinPusher\qa-$qa")){throw 'Unexpected profile path'}
Move-Item -LiteralPath $save -Destination "$session/profiles"
Write-Output $session
