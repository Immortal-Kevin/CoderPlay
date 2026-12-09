$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$engine=(Get-Item .tools/*win64.exe).FullName
$template=(Get-Item .tools/templates/windows_release_x86_64.exe).FullName
if((Get-FileHash $engine).Hash -ne 'A829242096D640007DE9FA93EA923D0F666D13D6A3B472A0231C820BE6DC7627' -or (Get-FileHash $template).Hash -ne '78CCC576E8F8BFFD7EF6AD6F36EBD72A41E609A1052225A55B3407C96EA84065'){throw 'Tool hash mismatch'}
$dest=".tools/build-$([guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Force $dest | Out-Null
& (Get-Item .tools/*console.exe) --headless --path src --export-release Windows "../$dest/CoinPusher.exe" *> .tools/export.log
if($LASTEXITCODE -or (Select-String -Path .tools/export.log -Pattern 'SCRIPT ERROR|^ERROR:')){throw 'See .tools/export.log'}
Copy-Item LICENSE,NOTICE,THIRD_PARTY_NOTICES.md,ASSET_LICENSES.md,DEPENDENCIES.md,README.md -Destination $dest -Force
Copy-Item licenses -Destination $dest -Recurse -Force
Copy-Item docs/CoinPusher-Guide-ZH-EN.pdf -Destination $dest -Force
if((Get-ChildItem $dest -Recurse -File).Count -ne 15){throw 'Unexpected package contents'}
New-Item -ItemType Directory -Force dist/CoinPusher | Out-Null
Copy-Item "$dest/*" -Destination dist/CoinPusher -Recurse -Force
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip="$PWD/dist\CoinPusher-1.0.1-win64.zip"
if(Test-Path $zip){Remove-Item -LiteralPath $zip}
[IO.Compression.ZipFile]::CreateFromDirectory("$PWD/$dest",$zip)
& "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /codepage:65001 /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Windows.Forms.dll /resource:dist\CoinPusher-1.0.1-win64.zip,portable /out:dist\CoinPusher-1.0.1-Setup.exe scripts\Setup.cs
if($LASTEXITCODE){throw 'Installer compilation failed'}
Get-ChildItem dist\CoinPusher-1.0.1* | Select-Object Name,Length

