param([string[]]$Cases=@('255','500','1000','1600','2000','5000','normal','giant','tower','jackpot','capacity'))
Set-Location "$PSScriptRoot/.."
$godot=(Get-Item .tools/*win64.exe).FullName
foreach($case in $Cases){
 $log="$PWD/.tools/bench-$case.log"
 $p=Start-Process $godot -ArgumentList "--path src --audio-driver Dummy --log-file $log --script ../tests/bench.gd -- bench $case" -WindowStyle Hidden -PassThru
 $peak=0; $cpu=0; $watch=[Diagnostics.Stopwatch]::StartNew()
 while(!$p.WaitForExit(100)){
  $p.Refresh()
  $peak=[math]::Max([long]$peak,[long]$p.WorkingSet64)
  $cpu=$p.TotalProcessorTime.TotalSeconds
  if($watch.Elapsed.TotalSeconds -gt 65){$p.Kill();break}
 }
 $line=Get-Content $log | Where-Object {$_ -like 'RESULT *'} | Select-Object -Last 1
 if(!$line){Write-Output "ERROR $case";continue}
 $data=$line.Substring(7) | ConvertFrom-Json
 $data | Add-Member peakBytes $peak
 $data | Add-Member cpuCores ($cpu/$watch.Elapsed.TotalSeconds)
 $data | ConvertTo-Json -Compress -Depth 6 | Add-Content docs/bench-1.0.1.jsonl
 Write-Output "$case $($data.fps) $($data.leaks)"
}

