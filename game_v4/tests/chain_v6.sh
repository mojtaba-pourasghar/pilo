#!/bin/bash
## Levels 3..6 as a player lives them: the OLD part (A) and then the NEW part (B) in the SAME save (deed, the work W), with the V6 bots
## (Q168: replaces the pre-V6 play_bot chains). With the deed and without it; B must be finishable both ways.
## Usage: tests/chain_v6.sh <level 3..6> [seed]
cd "$(dirname "$0")/.."
export OWNER_MENU=0                        # (Q170: robots never meet the owner's test menu)
N=$1
SEED=${2:-1}
T=$(mktemp -d)
fail=0
for deed in "" "--nodeed"; do
  rm -rf "${T:?}/save"; mkdir -p "$T/save"
  run() { TMPDIR=$T/save EC_PATH=$T/save/ec.json PROGRESS_PATH=$T/save/pr.json STORY_PATH=$T/save/st.json CARDS_PATH=$T/save/c.json \
      DEEDS_PATH=$T/save/deeds.json PIECES_PATH=$T/save/pieces.json PROFILE_PATH=$T/save/none.json KEEP_SAVE=1 V6_TAG=chain${N}_$SEED \
      timeout 900 godot --headless --path . --fixed-fps 60 -s "res://tests/$1.gd" -- --seed=$SEED "${@:2}" 2>&1 | grep -aE "played|^FAIL|checks|SCRIPT"; }
  a=$(run l${N}a_bot $deed); rm -f "$T/save/ec.json"
  b=$(run l${N}b_bot --chain $deed)
  printf 'A %s\n%s\nB %s\n%s\n' "${deed:-(deed)}" "$a" "${deed:-(deed)}" "$b"
  echo "$a" | grep -q ", 0 failed" && echo "$b" | grep -q ", 0 failed" || fail=1
done
rm -rf "${T:?}"
echo "chain_v6 l$N: fail=$fail"
exit $fail
