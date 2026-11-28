param([Parameter(Mandatory=$true)][string]$PayloadDir,[Parameter(Mandatory=$true)][string]$OutputExe)
$ErrorActionPreference='Stop'
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$payload=(Resolve-Path -LiteralPath $PayloadDir).Path
$output=[IO.Path]::GetFullPath($OutputExe)
$work=Join-Path ([IO.Path]::GetDirectoryName($output)) ('setup-build-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work -Force | Out-Null
foreach($name in @('oh my god.exe','oh my god.pck','game_icon.ico')) {Copy-Item -LiteralPath (Join-Path $payload $name) -Destination (Join-Path $work $name)}
$icon=Join-Path $work 'game_icon.ico'
$uninstall=Join-Path $work 'Uninstall.exe'
& $compiler /nologo /codepage:65001 /target:winexe /reference:System.Windows.Forms.dll "/win32icon:$icon" "/out:$uninstall" (Join-Path $PSScriptRoot 'Uninstall.cs')
if($LASTEXITCODE -ne 0) {throw 'Uninstaller compilation failed'}
$zip=Join-Path $work 'Payload.zip'
$files=@('oh my god.exe','oh my god.pck','game_icon.ico','Uninstall.exe') | ForEach-Object {Join-Path $work $_}
Compress-Archive -LiteralPath $files -DestinationPath $zip -CompressionLevel Optimal
& $compiler /nologo /codepage:65001 /target:winexe /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll "/win32icon:$icon" "/resource:$zip,GamePayload" "/resource:$icon,GameIcon" "/out:$output" (Join-Path $PSScriptRoot 'Setup.cs')
if($LASTEXITCODE -ne 0) {throw 'Setup compilation failed'}
Write-Output "SETUP_READY $output"
