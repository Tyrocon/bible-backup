@echo off
rem Downloads extra ePub Bibles from eBible.org. Free to share unchanged, not to sell or alter.
cd /d "%~dp0"
set "BIBLE_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression (([IO.File]::ReadAllText($env:BIBLE_SELF) -split '#=PS=#')[-1])"
echo.
pause
exit /b
#=PS=#
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = (Get-Location).ProviderPath; $ok = 0; $bad = 0
$dir = Join-Path $root 'More languages'
[void][IO.Directory]::CreateDirectory($dir)
$list = @'
hin2017|Hindi - Indian Revised Version
benirv|Bengali - Indian Revised Version
urdgvu|Urdu - Geo Version
pesOPV|Persian - Old Version
swhonen|Swahili - Neno
indayt|Indonesian - Alkitab Yang Terbuka
thaKJV|Thai - KJV
hat|Haitian Creole - Bib La
hrv|Croatian - Sveta Biblija
srp1865|Serbian - Sveta Biblija 1865
ukronpu|Ukrainian - New Testament and Psalms
turytc|Turkish - YTC (partial OT)
'@
foreach ($line in ($list -split "`r?`n")) {
  $id, $name = $line.Trim() -split '\|', 2
  if (-not $name) { continue }
  $f = Join-Path $dir ($name + '.epub')
  if (Test-Path -LiteralPath $f) { Write-Host ('Already have: ' + $name); continue }
  Write-Host ('Getting ' + $name + '...')
  $part = Join-Path $dir ($id + '.part')
  try {
    Invoke-WebRequest -UseBasicParsing -Uri ('https://ebible.org/epub/' + $id + '.epub') -OutFile $part
    $z = [IO.Compression.ZipFile]::OpenRead($part); $count = $z.Entries.Count; $z.Dispose()
    if ($count -lt 3) { throw 'bad file' }
    Move-Item -LiteralPath $part -Destination $f
    $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower()
    [IO.File]::AppendAllText((Join-Path $root 'CHECKSUMS.txt'), $h + '  ./More languages/' + $name + ".epub`n")
    $ok++
  } catch {
    if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part }
    Write-Host '   could not get it'; $bad++
  }
  Start-Sleep -Seconds 2
}
Write-Host ''; Write-Host ('Finished. New: ' + $ok + '   Failed: ' + $bad)
Write-Host 'Failed ones can be looked up by hand at https://ebible.org'
