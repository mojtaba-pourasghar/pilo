#!/bin/bash
## Level 8 as a player lives it: the OLD part (A) and then the NEW part (B) in the SAME save (deed, P7, W8), with the V6 bots.
##   A with the song stone kept lit -> B's guardian starts with a shorter bar; without it B is still finishable.
## Usage: tests/chain_bot_l8.sh [seed]
cd "$(dirname "$0")/.."
export OWNER_MENU=0                        # (Q170: robots never meet the owner's test menu)
SEED=${1:-1}
T=$(mktemp -d)
fail=0
for deed in "" "--nodeed"; do
  rm -rf "${T:?}/save"; mkdir -p "$T/save"
  run() { TMPDIR=$T/save EC_PATH=$T/save/ec.json PROGRESS_PATH=$T/save/pr.json STORY_PATH=$T/save/st.json CARDS_PATH=$T/save/c.json \
      DEEDS_PATH=$T/save/deeds.json PIECES_PATH=$T/save/pieces.json KEEP_SAVE=1 V6_TAG=chain8_$SEED \
      timeout 900 godot --headless --path . --fixed-fps 60 -s "res://tests/$1.gd" -- --seed=$SEED "${@:2}" 2>&1 | grep -aE "played|^FAIL|checks|SCRIPT"; }
  a=$(run l8a_bot $deed); rm -f "$T/save/ec.json"
  b=$(run l8b_bot --chain $deed)
  printf 'A %s\n%s\nB %s\n%s\n' "${deed:-(deed)}" "$a" "${deed:-(deed)}" "$b"
  echo "$a" | grep -q ", 0 failed" && echo "$b" | grep -q ", 0 failed" || fail=1
done
rm -rf "${T:?}"
echo "chain_bot_l8: fail=$fail"
exit $fail
