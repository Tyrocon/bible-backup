#!/bin/sh
# Checks every file in this folder against CHECKSUMS.txt. Changes nothing.
# To run: open a terminal in this folder and type:  sh "Check This Copy (Linux).sh"
cd "$(dirname "$0")" || exit 1
if [ ! -s CHECKSUMS.txt ]; then echo "CHECKSUMS.txt is missing. Put this file inside the Bible Backup folder."; exit 2; fi
if command -v sha256sum >/dev/null 2>&1; then CHECK="sha256sum"; else CHECK="shasum -a 256"; fi
echo "Checking every file. This can take a few minutes..."
OUT=$($CHECK -c CHECKSUMS.txt 2>&1); R=$?
if [ $R -eq 0 ]; then echo "GOOD: every file is intact."
else echo "$OUT" | grep -v ': OK$'; echo "PROBLEM: the files above are damaged or missing. Recopy this card from a good copy."; fi
if [ -t 0 ]; then printf "Press Return to close. "; read -r _; fi
exit $R
