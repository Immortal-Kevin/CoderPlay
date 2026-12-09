Add-Type @"
using System;
using System.Runtime.InteropServices;
public class CoinPusherQA {
 delegate bool EnumProc(IntPtr h, IntPtr arg);
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc fn,IntPtr arg);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, System.Text.StringBuilder name,int count);
 [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 public static bool Close(uint pid) {
  bool sent=false;
  EnumWindows((h,arg)=>{uint id;GetWindowThreadProcessId(h,out id);
   if(id==pid){var title=new System.Text.StringBuilder(256);GetWindowText(h,title,256);
    if(title.ToString()=="CoinPusher")sent=PostMessage(h,16,IntPtr.Zero,IntPtr.Zero);}
   return !sent;},IntPtr.Zero);
  return sent;
 }
}
"@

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
 if((Get-FileHash "$dir/CoinPusher-Guide-ZH-EN.pdf").Hash -ne (Get-FileHash docs/CoinPusher-Guide-ZH-EN.pdf).Hash){throw 'Missing or incorrect guide'}
 $files=Get-ChildItem $dir -File -Recurse
 foreach($f in $files){
  $relative=[IO.Path]::GetRelativePath($dir,$f.FullName)
  if((Get-FileHash $f.FullName).Hash -ne (Get-FileHash "$root/dist/CoinPusher/$relative").Hash){throw "Hash error $relative"}
 }
 if($files.Count -ne 15){throw 'Missing files'}
 $log="$session/$type.log"
 $binary=if($type -eq "portable"){"$dir/CoinPusher.exe"}else{$shortcut.TargetPath}
 $p=Start-Process $binary -Environment @{COINPUSHER_QA_ID=$qa} -ArgumentList "--log-file $log" -WorkingDirectory $dir -PassThru -WindowStyle Hidden
 Start-Sleep -Seconds 5
 $p.Refresh()
 if($p.HasExited){throw "Startup failed $log"}
 $ram=$p.WorkingSet64
 if(![CoinPusherQA]::Close($p.Id)){throw "Close failed $log"}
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
