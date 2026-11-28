param([Parameter(Mandatory=$true)][string]$MsiPath)
$ErrorActionPreference='Stop'
$installer=New-Object -ComObject WindowsInstaller.Installer
$database=$installer.OpenDatabase((Resolve-Path -LiteralPath $MsiPath).Path,0)
function Read-MsiRows([string]$Sql,[int]$Columns=2) {
    $view=$database.OpenView($Sql)
    $view.Execute() | Out-Null
    $rows=@()
    while($null -ne ($record=$view.Fetch())) {
        $values=@()
        for($i=1;$i -le $Columns;$i++) {$values+=$record.StringData($i)}
        $rows+=,@($values)
    }
    $view.Close() | Out-Null
    return ,$rows
}
$properties=@{}
foreach($row in (Read-MsiRows 'SELECT `Property`, `Value` FROM `Property`')) {$properties[$row[0]]=$row[1]}
if($properties.WIXUI_INSTALLDIR -ne 'INSTALLFOLDER') {throw 'Missing selectable installation folder'}
if($properties.ALLUSERS -eq '1') {throw 'Expected per-user installation'}
if($properties.ProductName -ne 'oh my god') {throw 'Unexpected product'}
$files=Read-MsiRows 'SELECT `File`, `FileSize` FROM `File`'
if($files.Count -ne 3) {throw 'Expected EXE, PCK and icon'}
$events=Read-MsiRows 'SELECT `Dialog_`, `Control_`, `Event`, `Argument` FROM `ControlEvent`' 4
$browse=@($events | Where-Object {$_[2] -eq 'SpawnDialog' -and $_[3] -eq 'BrowseDlg'})
if($browse.Count -eq 0) {throw 'No folder browse action'}
$shortcuts=Read-MsiRows 'SELECT `Shortcut`, `Target` FROM `Shortcut`'
if($shortcuts.Count -ne 2) {throw 'Expected desktop and Start menu shortcuts'}
Write-Output 'MSI_TABLES_PASS: per-user, configurable folder, browse dialog, game payload, two shortcuts'
