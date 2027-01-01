#!/bin/bash
# Copies this whole folder to a memory card, then checks every file.
# It never erases or formats anything.
cd "$(dirname "$0")" || exit 1
SRC="$PWD"; NAME="Bible Backup"
VOLROOT="${VOLROOT:-/Volumes}"
export COPYFILE_DISABLE=1
finish() { echo; read -r -p "Press Return to close. " _; exit "$1"; }

echo "Checking the master copy first..."
if ! shasum -a 256 -c CHECKSUMS.txt >/tmp/bible_check.$$ 2>&1; then
  grep -v ': OK$' /tmp/bible_check.$$
  echo "STOPPED: the master copy has a damaged or missing file."; finish 1
fi
echo "Master copy is good."
while true; do
  echo; echo "Put in a card, then choose it:"
  CARDS=(); i=0
  for v in "$VOLROOT"/*; do
    [ -d "$v" ] && [ -w "$v" ] && [ ! -L "$v" ] || continue
    if [ "$VOLROOT" = "/Volumes" ]; then
      info=$(diskutil info "$v" 2>/dev/null) || continue
      echo "$info" | grep -Eq 'Removable Media: +Removable|Device Location: +External|Protocol: +(USB|Secure Digital)' || continue
      echo "$info" | grep -q 'Protocol: *Disk Image' && continue
    fi
    i=$((i+1)); CARDS[$i]="$v"
    echo "  $i) $(basename "$v")   ($(df -h "$v" | awk 'NR==2{print $4}') free)"
  done
  [ $i -eq 0 ] && echo "  (no cards found)"
  read -r -p "Type a number, R to look again, or Q to quit: " a
  case "$a" in [Qq]*) exit 0;; [Rr]*|"") continue;; *[!0-9]*) continue;; esac
  CARD="${CARDS[$a]}"; [ -n "$CARD" ] || continue
  case "$SRC/" in "$CARD"/*) echo "That is the disk this folder is on."; continue;; esac
  need=$(du -sk "$SRC" | awk '{print $1}'); free=$(df -k "$CARD" | awk 'NR==2{print $4}')
  have=0; [ -d "$CARD/$NAME" ] && have=$(du -sk "$CARD/$NAME" | awk '{print $1}')
  if [ $((free+have)) -lt $((need+20000)) ]; then echo "Not enough room on that card."; continue; fi
  echo "This puts a folder named \"$NAME\" on \"$(basename "$CARD")\". Other files stay as they are."
  read -r -p "Go ahead? (y/n) " y; case "$y" in [Yy]*) ;; *) continue;; esac
  mkdir -p "$CARD/$NAME" && cp -R "$SRC/." "$CARD/$NAME/" ; sync
  echo "Checking the card. This can take a few minutes..."
  if (cd "$CARD/$NAME" && shasum -a 256 -c CHECKSUMS.txt) >/tmp/bible_check.$$ 2>&1; then
    echo "DONE: every file on \"$(basename "$CARD")\" matches. Eject it before pulling it out."
  else
    grep -v ': OK$' /tmp/bible_check.$$
    echo "PROBLEM: some files did not copy correctly. Try again or use another card."
  fi
done
