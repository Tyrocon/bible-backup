#!/bin/bash
# To run: open a terminal in this folder and type:  bash "Get More Languages (Linux).sh"
# Downloads extra ePub Bibles from eBible.org into "More languages".
# These are free to share unchanged, but not to sell or alter. See READ ME.txt.
cd "$(dirname "$0")" || exit 1
if command -v sha256sum >/dev/null 2>&1; then SUM="sha256sum"; else SUM="shasum -a 256"; fi
command -v curl >/dev/null 2>&1 || { echo "Please install curl first."; exit 1; }
BASE="${BASE:-https://ebible.org/epub}"; ok=0; bad=0
while IFS='|' read -r id name; do
  [ -n "$id" ] || continue
  f="More languages/$name.epub"
  if [ -s "$f" ]; then echo "Already have: $name"; continue; fi
  echo "Getting $name..."
  if curl -fsSL --retry 2 -o "$f.part" "$BASE/$id.epub" && [ "$(head -c 2 "$f.part")" = "PK" ]; then
    mv "$f.part" "$f"; $SUM "./$f" >> CHECKSUMS.txt; ok=$((ok+1))
  else rm -f "$f.part"; echo "   could not get it"; bad=$((bad+1)); fi
  sleep 2
done <<LIST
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
LIST
echo; echo "Finished. New: $ok   Failed: $bad"
echo "Failed ones can be looked up by hand at https://ebible.org"
read -r -p "Press Return to close. " _
