param([string]$Python=(Join-Path $env:USERPROFILE 'anaconda3\python.exe'))
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
New-Item -ItemType Directory -Path work,dist -Force | Out-Null
& $Python -X utf8 -B generate.py
if($LASTEXITCODE -ne 0){throw 'Catalog failed'}
& $Python -X utf8 -B build.py
if($LASTEXITCODE -ne 0){throw 'BA2 build failed'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$mod=(Resolve-Path -LiteralPath '.\dist\Pocket76.ba2').Path
$zip=Join-Path $PSScriptRoot 'dist\Pocket76-0.3.7-FO76-1.7.28.16.zip'
$tmp=$zip+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
    $pkg=[IO.Compression.ZipFile]::Open($tmp,'Create')
    try{[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($pkg,$mod,'Pocket76.ba2') | Out-Null}
    finally{$pkg.Dispose()}
    $read=[IO.Compression.ZipFile]::OpenRead($tmp)
    try{
        if($read.Entries.Count -ne 1 -or $read.Entries[0].FullName -ne 'Pocket76.ba2'){throw 'Unexpected package entries'}
        $stream=$read.Entries[0].Open()
        try{if((Get-FileHash -InputStream $stream).Hash -ne (Get-FileHash -LiteralPath $mod).Hash){throw 'Release verification failed'}}
        finally{$stream.Dispose()}
    }finally{$read.Dispose()}
    if(Test-Path -LiteralPath $zip){[IO.File]::Replace($tmp,$zip,(Join-Path $PSScriptRoot 'work\previous-build.zip'))}else{[IO.File]::Move($tmp,$zip)}
}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}
"Verified $zip"
