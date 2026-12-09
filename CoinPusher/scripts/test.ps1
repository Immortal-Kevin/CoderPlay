$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$engine=(Get-Item .tools/*console.exe).FullName
foreach($suite in 'physics','rear','core','reward','input','save','lifecycle'){
 $out=& $engine --headless --path src --fixed-fps 60 --quit-after 560 --script "../tests/$suite.gd" -- integration 2>&1
 $out | Set-Content ".tools/$suite.log"
 if($LASTEXITCODE -or ($out -match 'ERROR|^FAIL ') -or !($out -match 'assertions completed|failures=0|P1 count')){throw "Failed $suite $out"}
 Write-Output "$suite $($out[-1])"
}

