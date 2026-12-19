#!/bin/bash
# tools/build.sh <folder with your game and its 1.8c update> <prod.keys> [iphone|ipad|mac]
# The result is local/EaSportsFc27.ipa (unsigned), or for mac the command that starts the test version.
set -euo pipefail
[ $# -ge 2 ] || { sed -n '2,3p' "$0"; exit 1; }
abs() { (cd "$(dirname "$1")" && echo "$PWD/$(basename "$1")"); }
game=$(abs "$1"); keys=$(abs "$2"); target=${3:-iphone}
cd "$(dirname "$0")/.."; root=$PWD
[ -f nx18/.fc27-patched ] || { echo "run tools/setup.sh first"; exit 1; }
mkdir -p local; echo "DM_AUDIO_IO_MS=10" > local/env.txt      # a 10 ms sound buffer
common=("$game" -k "$keys" --title-id 0100C49025D3E000 -p v262144 --work-dir "$root/local/build" --progress lines)
cd nx18; export PATH="$PWD/.venv/bin:$PATH"
case $target in
  iphone|ipad) python scripts/build_ipa_from_nsp.py "${common[@]}" --platform ios --device "$target" --env-file "$root/local/env.txt" -o "$root/local/EaSportsFc27.ipa" ;;
  mac) python scripts/build_ipa_from_nsp.py "${common[@]}" --platform mac
       echo "Start it with the command above and DM_ALIAS_SIZE=0x150000000 in front (docs/BUILDING.md, Testing on a Mac)" ;;
  *) echo "unknown target: $target"; exit 1 ;;
esac
