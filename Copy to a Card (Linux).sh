#!/bin/bash
# Copies this whole folder to a memory card, then checks every file.
# To run: open a terminal in this folder and type:  bash "Copy to a Card (Linux).sh"
# It never erases or formats anything.
cd "$(dirname "$0")" || exit 1
SRC="$PWD"; NAME="Bible Backup"
# Places where Linux mounts cards
if [ -n "$CARDROOT" ]; then SPOTS=("$CARDROOT/*"); else SPOTS=("/media/$USER/*" "/run/media/$USER/*" "/media/*" "/mnt/*"); fi
if command -v sha256sum >/dev/null 2>&1; then SUM="sha256sum"; else SUM="shasum -a 256"; fi
finish() { echo; read -r -p "Press Return to close. " _; exit "$1"; }

echo "Checking the master copy first..."
if ! $SUM -c CHECKSUMS.txt >/tmp/bible_check.$$ 2>&1; then
  grep -v ': OK$' /tmp/bible_check.$$
  echo "STOPPED: the master copy has a damaged or missing file."; finish 1
fi
echo "Master copy is good."
while true; do
  echo; echo "Put in a card, then choose it:"
  CARDS=(); i=0
  while IFS= read -r v; do
    [ -d "$v" ] && [ -w "$v" ] && [ ! -L "$v" ] || continue
    [ -n "$CARDROOT" ] || mountpoint -q "$v" || continue
    i=$((i+1)); CARDS[$i]="$v"
    echo "  $i) $(basename "$v")   ($(df -h "$v" | awk 'NR==2{print $4}') free)"
  done < <(for s in "${SPOTS[@]}"; do compgen -G "$s"; done | sort -u)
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
  if (cd "$CARD/$NAME" && $SUM -c CHECKSUMS.txt) >/tmp/bible_check.$$ 2>&1; then
    echo "DONE: every file on \"$(basename "$CARD")\" matches. Eject it before pulling it out."
  else
    grep -v ': OK$' /tmp/bible_check.$$
    echo "PROBLEM: some files did not copy correctly. Try again or use another card."
  fi
done
