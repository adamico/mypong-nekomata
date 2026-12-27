#!/usr/bin/env bash
# Exports the game without what only its making needs: Nekomata puts every .lua file of the folder
# it's given in the builds, so this gives it a copy with the game alone. With no options it makes every
# build, in export/. Options go to `nekomata export`: `./export.sh --target web` makes one, right here.
cd "$(dirname "$0")" || exit 1
set -euo pipefail

copy=$(mktemp -d)
trap 'rm -rf "$copy"' EXIT

git ls-files -z -- '*.lua' '*.png' \
   ':!tests' ':!tests.lua' ':!play_through.lua' ':!meta' ':!docs' \
   ':!sounds/main.lua' ':!sounds/board.lua' ':!sounds/board_view.lua' ':!sounds/made_up_rally.lua' \
   | tar --null -T - -cf - | tar -xf - -C "$copy"

"${NEKOMATA:-nekomata}" export "$@" "$copy"
