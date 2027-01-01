@echo off
rem Copies this folder to a memory card and checks it. Never erases or formats.
cd /d "%~dp0"
set "BIBLE_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression (([IO.File]::ReadAllText($env:BIBLE_SELF) -split '#=PS=#')[-1])"
echo.
pause
exit /b
#=PS=#
$ErrorActionPreference = 'Stop'
$src = (Get-Location).ProviderPath.TrimEnd('\')
function Test-Copy($root) {
  $bad = 0; $n = 0
  $list = Join-Path $root 'CHECKSUMS.txt'
  if (-not (Test-Path -LiteralPath $list)) { Write-Host 'CHECKSUMS.txt is missing.'; return $false }
  foreach ($l in [IO.File]::ReadAllLines($list)) {
    if ($l.Length -lt 67) { continue }
    $n++; $f = Join-Path $root ($l.Substring(66) -replace '^\./', '' -replace '/', '\')
    $h = $null
    if (Test-Path -LiteralPath $f) { $h = Get-FileHash -LiteralPath $f -Algorithm SHA256 -ErrorAction SilentlyContinue }
    if (-not $h -or $h.Hash -ne $l.Substring(0, 64)) { Write-Host ('DAMAGED OR MISSING: ' + $f); $bad++ }
  }
  return (($n -gt 0) -and ($bad -eq 0))
}
Write-Host 'Checking the master copy first. This can take a few minutes...'
if (-not (Test-Copy $src)) { Write-Host 'STOPPED: the master copy has a problem.'; return }
Write-Host 'Master copy is good.'
while ($true) {
  $letters = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2' | ForEach-Object { $_.DeviceID.Substring(0, 1) })
  try {
    $letters += @(Get-Disk | Where-Object { 'USB', 'SD', 'MMC' -contains [string]$_.BusType -and -not $_.IsBoot -and -not $_.IsSystem } | Get-Partition | Where-Object { $_.DriveLetter } | ForEach-Object { [string]$_.DriveLetter })
  } catch { }
  $letters = @($letters | Where-Object { $_ -match '^[A-Za-z]$' } | Sort-Object -Unique)
  $cards = @(foreach ($d in $letters) { $i = New-Object IO.DriveInfo $d; if ($i.IsReady) { $i } })
  Write-Host ''; Write-Host 'Put in a card, then choose it:'
  for ($k = 0; $k -lt $cards.Count; $k++) { Write-Host ('  {0}) {1} {2}  ({3:N1} GB free)' -f ($k + 1), $cards[$k].Name, $cards[$k].VolumeLabel, ($cards[$k].AvailableFreeSpace / 1GB)) }
  if ($cards.Count -eq 0) { Write-Host '  (no cards found)' }
  $a = Read-Host 'Type a number, R to look again, or Q to quit'
  if ($a -match '^[Qq]') { return }
  if ($a -notmatch '^\d{1,3}$' -or [int]$a -lt 1 -or [int]$a -gt $cards.Count) { continue }
  $card = $cards[[int]$a - 1]
  if ($src.Substring(0, 1) -eq $card.Name.Substring(0, 1)) { Write-Host 'That is the disk this folder is on.'; continue }
  $dst = Join-Path $card.Name 'Bible Backup'
  $need = (Get-ChildItem -LiteralPath $src -Recurse -File -Force | Measure-Object Length -Sum).Sum
  $have = 0
  if (Test-Path -LiteralPath $dst) { $have = [long](Get-ChildItem -LiteralPath $dst -Recurse -File -Force | Measure-Object Length -Sum).Sum }
  if (($card.AvailableFreeSpace + $have) -lt ($need + 20MB)) { Write-Host 'Not enough room on that card.'; continue }
  Write-Host ('This puts a folder named "Bible Backup" on ' + $card.Name + '. Other files stay as they are.')
  if ((Read-Host 'Go ahead? (y/n)') -notmatch '^[Yy]') { continue }
  Write-Host 'Copying...'
  & robocopy.exe $src $dst /E /IS /IT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
  $copied = $LASTEXITCODE -lt 8
  Write-Host 'Checking the card. This can take a few minutes...'
  if ((Test-Copy $dst) -and $copied) { Write-Host 'DONE: every file on the card matches. Eject it before pulling it out.' }
  else { Write-Host 'PROBLEM: some files did not copy correctly. Try again or use another card.' }
}
