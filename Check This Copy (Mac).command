#!/bin/bash
# Run this from a card once a year to make sure nothing has gone bad.
cd "$(dirname "$0")" || exit 1
echo "Checking every file..."
OUT=$(shasum -a 256 -c CHECKSUMS.txt 2>&1); R=$?
if [ $R -eq 0 ]; then echo "GOOD: every file is intact."
else echo "$OUT" | grep -v ': OK$'; echo "PROBLEM: the files above are damaged or missing. Recopy this card from a good copy."; fi
echo; read -r -p "Press Return to close. " _
