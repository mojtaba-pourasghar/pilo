#!/bin/bash
## Level 2 as a player lives it: the OLD part (A) and then the NEW part (B) in the SAME save (deed bridge_wedges, W2), with the V6 bot
## (Q168: replaces the pre-V6 play_bot chain, which got stuck in today's level). One route each way; A and B run in one process.
##   With the wedges' deed B shows the whole bridge; without it (--nodeed) B is still finishable.
## Usage: tests/chain_bot_l2.sh [seed]
cd "$(dirname "$0")/.."
export OWNER_MENU=0                        # (Q170: robots never meet the owner's test menu)
SEED=${1:-1}
T=$(mktemp -d)
fail=0
for deed in "" "--nodeed"; do
  rm -rf "${T:?}/save"; mkdir -p "$T/save"
  out=$(TMPDIR=$T/save EC_PATH=$T/save/ec.json PROGRESS_PATH=$T/save/pr.json STORY_PATH=$T/save/st.json CARDS_PATH=$T/save/c.json \
      DEEDS_PATH=$T/save/deeds.json PIECES_PATH=$T/save/pieces.json PROFILE_PATH=$T/save/none.json V6_TAG=chain2_$SEED \
      timeout 900 godot --headless --path . --fixed-fps 60 -s res://tests/v6_bot.gd -- --seed=$SEED $deed 2>&1 | grep -aE "played|^FAIL|checks|SCRIPT")
  printf 'A -> B %s\n%s\n' "${deed:-(deed)}" "$out"
  echo "$out" | grep -q ", 0 failed" && echo "$out" | grep -q "L2-A played" && echo "$out" | grep -q "L2-B played" || fail=1
done
rm -rf "${T:?}"
echo "chain_bot_l2: fail=$fail"
exit $fail
