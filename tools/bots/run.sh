#!/usr/bin/env bash
# Playtest bots: runs tools/bots/playthrough_test.lua once per run index (the Lua sandbox has no os/io, so each run is a
# copy of the file with its index written in), several at a time, and times each. Logs go to OUT (default: a folder
# under the build). Usage: tools/bots/run.sh [first] [last] [parallel]   e.g. tools/bots/run.sh 1 10 4
set -euo pipefail
cd "$(dirname "$0")/../.."
FIRST=${1:-1}
LAST=${2:-10}
PAR=${3:-4}
BIN=${BIN:-build/linux-debug/fukuruma}
OUT=${OUT:-build/bots}
mkdir -p "$OUT"
one() {
  local i=$1 dir="$OUT/run$1"
  rm -rf "$dir" && mkdir -p "$dir"
  sed "s/^local RUN = 0 /local RUN = $i /" tools/bots/playthrough_test.lua > "$dir/playthrough_test.lua"
  local t0=$(date +%s.%N)
  nice "$BIN" --test "$dir" > "$OUT/run$i.log" 2>&1 || true
  local t1=$(date +%s.%N)
  printf 'BOT run=%d WALL %.1f s\n' "$i" "$(echo "$t1 - $t0" | bc)" >> "$OUT/run$i.log"
}
export -f one
export OUT BIN
seq "$FIRST" "$LAST" | xargs -P "$PAR" -I{} bash -c 'one {}'
grep -h "END outcome\|WALL\|LUA ERROR" "$OUT"/run*.log
