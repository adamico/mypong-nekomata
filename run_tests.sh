#!/usr/bin/env bash
# Runs the test suite in the engine. Without a window or sound
cd "$(dirname "$0")" || exit 1

engine=${NEKOMATA:-nekomata}

# Warns when the engine is older than .nekomata-version, or has a newer major version.
needed=$(<.nekomata-version)
installed=$("$engine" --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)
oldest=$(printf '%s\n' "$needed" "$installed" | sort -V | head -n 1)
if [[ $oldest != "$needed" || ${installed%%.*} != "${needed%%.*}" ]]; then
   echo "WARNING: the game needs Nekomata $needed or a later ${needed%%.*}.x, and this is ${installed:-unknown}" >&2
fi

# Each part runs in an engine of its own, on a core of its own. They need a saved-data folder each, as `nekomata check`
# keeps it to itself.
PARTS=4
data=$(mktemp -d) || exit 1
trap 'rm -rf "$data"' EXIT

run_part() {
   mkdir "$data/$1"
   TESTS_PART=$1/$PARTS XDG_DATA_HOME=$data/$1 timeout "$2" "$engine" check tests.lua >"$data/$1.out" 2>&1
   local code=$?
   ((code != 124)) || echo "TIMED OUT: part $1 of the tests took over $2 seconds" >>"$data/$1.out"
}
for ((part = 1; part <= PARTS; part++)); do run_part "$part" "${1:-60}" & done
wait

passed=0 failed=0
for ((part = 1; part <= PARTS; part++)); do
   count=$(sed -nE 's/^TESTS OK: ([0-9]+) passed.*/\1/p' "$data/$part.out")
   if [[ -n $count ]]; then
      ((passed += count))
   else
      grep -v "^ALSA" "$data/$part.out"
      failed=1
   fi
done
((failed == 0)) || exit 1
echo "TESTS OK: $passed passed"
