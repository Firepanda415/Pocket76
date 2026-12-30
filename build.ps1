param(
    [string]$Python=(Join-Path $env:USERPROFILE 'anaconda3\python.exe'),
    [Alias('D')][switch]$Diagnostics,
    [switch]$Dev
)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$debugLabel='D11'
$releaseVersion='2.0.3'
$releaseDate='2026-12-29'
if($Dev){
    Write-Host "[1] Debug $debugLabel    [2] Release    [Esc] Cancel"
    $key=if([Console]::IsInputRedirected){[Console]::Read()}else{[int][Console]::ReadKey($true).KeyChar}
    switch($key){
        49 {$Diagnostics=$true}
        50 {$Diagnostics=$false}
        default {return}
    }
}
New-Item -ItemType Directory -Path work,dist -Force | Out-Null
& $Python -X utf8 -B generate.py
if($LASTEXITCODE -ne 0){throw 'Catalog failed'}
$flags=@()
if($Diagnostics){$flags+=@('--diagnostics','--debug-label',$debugLabel)}
& $Python -X utf8 -B build.py @flags
if($LASTEXITCODE -ne 0){throw 'BA2 build failed'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$name=if($Diagnostics){'Pocket76InventoryTest.ba2'}else{'Pocket76.ba2'}
$mod=(Resolve-Path -LiteralPath (Join-Path 'dist' $name)).Path
$zipName=if($Diagnostics){"Pocket76-$releaseVersion-$debugLabel-debug.zip"}else{"Pocket76-$releaseVersion-$releaseDate-FO76-1.7.28.16.zip"}
$zip=Join-Path $PSScriptRoot "dist\$zipName"
$tmp=$zip+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
    $pkg=[IO.Compression.ZipFile]::Open($tmp,'Create')
    try{[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($pkg,$mod,$name) | Out-Null}
    finally{$pkg.Dispose()}
    $read=[IO.Compression.ZipFile]::OpenRead($tmp)
    try{
        if($read.Entries.Count -ne 1 -or $read.Entries[0].FullName -ne $name){throw 'Unexpected package entries'}
        $stream=$read.Entries[0].Open()
        try{if((Get-FileHash -InputStream $stream).Hash -ne (Get-FileHash -LiteralPath $mod).Hash){throw 'Release verification failed'}}
        finally{$stream.Dispose()}
    }finally{$read.Dispose()}
    if(Test-Path -LiteralPath $zip){[IO.File]::Replace($tmp,$zip,(Join-Path $PSScriptRoot "work\previous-$zipName"))}else{[IO.File]::Move($tmp,$zip)}
}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}
"Verified $zip"
