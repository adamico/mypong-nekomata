#!/usr/bin/env bash
# Plays Matches between CPU opponents, with Pick-ups and without, and prints how Pick-ups change them. It takes about a
# minute on four cores:
#
#   ./simulate.sh [Matches a pairing, 12] [pairings] [first seed, 1]
#
# A pairing is cyan's CPU level and orange's: 1 Rookie, 2 Club, 3 Pro, 4 Champion, 5 Adaptive, so "1:1 2:4" plays
# Rookie-Rookie and Club-Champion. 5:5 is Attract mode's Match. 12 Matches a pairing show a level's length and Points; to
# compare two numbers for a Pick-up, play 100 or more.
cd "$(dirname "$0")" || exit 1

matches=${1:-12} pairings=${2:-"1:1 2:2 3:3 4:4 5:5 1:2 2:3 3:4"} first=${3:-1}
export ENGINE=${NEKOMATA:-nekomata}
CHUNK=6 # Matches an engine plays before it makes room for another

# `nekomata check` keeps a game's saved-data folder to itself, so that each engine at work needs one of its own.
DATA=$(mktemp -d) || exit 1
export DATA
trap 'rm -rf "$DATA"' EXIT

play() {
   export SIMULATE=$1 XDG_DATA_HOME=$DATA/$1
   mkdir -p "$XDG_DATA_HOME"
   "$ENGINE" check --frames 1000 simulate.lua >"$XDG_DATA_HOME/output" 2>&1 || echo "FAILED $1" >>"$XDG_DATA_HOME/output"
   grep -E "^(SIM|FAILED)|[Ee]rror" "$XDG_DATA_HOME/output"
}
export -f play

for pairing in $pairings; do
   for pickups in on off; do
      for ((seed = first; seed < first + matches; seed += CHUNK)); do
         left=$((first + matches - seed))
         echo "$pairing:$pickups:$seed:$((left < CHUNK ? left : CHUNK))"
      done
   done
done | xargs -P "$(getconf _NPROCESSORS_ONLN)" -I{} bash -c 'play {}' >"$DATA/all"
python3 tools/simulation_report.py "$DATA/all"
