#!/bin/bash
set -e
cd "$(dirname "$0")/.."
out="ChessPall/Resources/openings.tsv"
mkdir -p "$(dirname "$out")"
printf "eco\tname\tpgn\n" > "$out"
for f in a b c d e; do
  curl -fsSL "https://raw.githubusercontent.com/lichess-org/chess-openings/master/$f.tsv" | tail -n +2 >> "$out"
done
wc -l "$out"
head -3 "$out"
