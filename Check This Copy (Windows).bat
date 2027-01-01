@echo off
rem Checks every file in this folder against CHECKSUMS.txt. Changes nothing.
cd /d "%~dp0"
echo Checking every file. This can take a few minutes...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$bad=0; $n=0; if (-not (Test-Path -LiteralPath 'CHECKSUMS.txt')) { Write-Host 'CHECKSUMS.txt is missing. Put this file inside the Bible Backup folder.'; exit 2 }; foreach ($l in [IO.File]::ReadAllLines((Join-Path $PWD.ProviderPath 'CHECKSUMS.txt'))) { if ($l.Length -lt 67) { continue }; $n++; $want=$l.Substring(0,64); $f=$l.Substring(66); if (-not (Test-Path -LiteralPath $f)) { Write-Host ('MISSING: ' + $f); $bad++; continue }; $h=Get-FileHash -LiteralPath $f -Algorithm SHA256 -ErrorAction SilentlyContinue; if (-not $h -or $h.Hash -ne $want) { Write-Host ('DAMAGED: ' + $f); $bad++ } }; if ($n -eq 0) { Write-Host 'PROBLEM: the checksum list is empty.'; exit 1 }; if ($bad -eq 0) { Write-Host ('GOOD: all ' + $n + ' files are intact.') } else { Write-Host ('PROBLEM: ' + $bad + ' file(s) damaged or missing. Recopy this card from a good copy.'); exit 1 }"
echo.
pause
