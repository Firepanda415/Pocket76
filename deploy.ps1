param([switch]$Disable,[switch]$TestPackage,[string]$Game='C:\Program Files (x86)\Steam\steamapps\common\Fallout76',
      [string]$Ini=(Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Fallout 76\Fallout76Custom.ini'))
$ErrorActionPreference='Stop'
$iniPath=(Resolve-Path -LiteralPath $Ini).Path
$data=Join-Path $Game 'Data'
$base=if($TestPackage){'Pocket76InventoryTest.ba2'}else{'Pocket76.ba2'}
$to=Join-Path $data $base
$source=Join-Path $PSScriptRoot "dist\$base"
$original=[IO.File]::ReadAllBytes($iniPath)
$enc=[Text.UTF8Encoding]::new($false,$true)
$contents=$enc.GetString($original)
$lines=[regex]::Matches($contents,'(?im)^[ \t]*sResourceArchive2List[ \t]*=[^\r\n]*')
if($lines.Count -ne 1){throw 'Archive list missing or ambiguous'}
$line=$lines[0]
$offset=$line.Value.IndexOf('=')+1
$old=$line.Value.Substring($offset)
$names=@($old.Split(',') | ForEach-Object {$_.Trim()} | Where-Object {$_ -ne '' -and $_ -notin 'Pocket76.ba2','Pocket76InventoryTest.ba2'})
$next=@()
if(!$Disable){
    if(Get-Process -Name Fallout76 -ErrorAction SilentlyContinue){throw 'Close Fallout 76 before replacing the HUD archive'}
    $exe=(Get-Item -LiteralPath (Join-Path $Game 'Fallout76.exe')).VersionInfo.FileVersion
    if($exe -ne '1.7.28.16'){throw 'Unexpected game version'}
    $version=(Get-Item -LiteralPath (Join-Path $Game 'dxgi.dll')).VersionInfo.FileVersion
    if(!$version -or [version]$version -lt [version]'0.7.45'){throw 'xScal 0.7.45 or newer is required'}
    if(!(Test-Path -LiteralPath $source)){throw 'Build the package first'}
    foreach($file in 'Pocket76.swfxl','Pocket76.swf'){
        if(Test-Path -LiteralPath (Join-Path $data "interface\$file")){throw "Loose Pocket76 file found: $file"}
    }
}
foreach($name in $names){
    if(!$Disable -and $name -eq 'HUDModLoader.ba2'){$next+=$base}
    $next+=$name
}
if(!$Disable -and $base -notin $next){$next+=$base}
$replaced=$contents.Substring(0,$line.Index+$offset)+($next -join ',')+$contents.Substring($line.Index+$line.Length)
$snapshot=Join-Path $PSScriptRoot ('work\original-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
if(!$Disable){
    $hash=(Get-FileHash -LiteralPath $source).Hash
    if(Test-Path -LiteralPath $to){
        if((Get-FileHash -LiteralPath $to).Hash -ne $hash){
            New-Item -ItemType Directory -Path $snapshot -Force | Out-Null
            Copy-Item -LiteralPath $to -Destination $snapshot
            Copy-Item -LiteralPath $source -Destination $to -Force
        }
    }else{Copy-Item -LiteralPath $source -Destination $to}
    if((Get-FileHash -LiteralPath $to).Hash -ne $hash){throw 'Package hash mismatch'}
}
if($contents -cne $replaced){
    New-Item -Path $snapshot -ItemType Directory -Force | Out-Null
    Copy-Item -LiteralPath $iniPath -Destination $snapshot
    $tmp=$iniPath+'.'+[Guid]::NewGuid().ToString('N')+'.tmp'
    try{
        [IO.File]::WriteAllBytes($tmp,$enc.GetBytes($replaced))
        if($enc.GetString([IO.File]::ReadAllBytes($iniPath)) -cne $contents){throw 'INI changed during deployment'}
        [IO.File]::Replace($tmp,$iniPath,(Join-Path $snapshot 'before.ini'))
    }finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}
    "Backup $snapshot"
}
if($enc.GetString([IO.File]::ReadAllBytes($iniPath)) -cne $replaced){throw 'Verify INI failed'}
"Active archives at next launch: "+($next -join ',')
