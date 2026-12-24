#!/bin/bash
## TASK_25 / TASK_51: the chain of level 8: play the OLD part (A, V6: l8a_bot) then the NEW part (B, still pre-V6: play_bot) in the
## same save, as a player would.
##   A with the deed done -> B shows its effect; without it B is still finishable.
## Scratch deeds file (DEEDS_PATH). Usage: tests/chain_bot_l8.sh [seed]
cd "$(dirname "$0")/.."
SEED=${1:-1}
export DEEDS_PATH=${DEEDS_PATH:-/tmp/deeds_chain_l8.json}
unset DEEDS
fail=0
for deed in 1 0; do
  for broute in main lower upper hidden; do
    rm -f "$DEEDS_PATH"
    flag=""; [ "$deed" = 0 ] && flag="--nodeed"
    a=$(KEEP_SAVE=1 EC_PATH=/tmp/chain_l8_ec.json PIECES_PATH=/tmp/chain_l8_pieces.json CARDS_PATH=/tmp/chain_l8_cards.json PROGRESS_PATH=/tmp/chain_l8_pr.json \
        V6_TAG=chain8_$SEED timeout 600 godot --headless --path . --fixed-fps 60 -s res://tests/l8a_bot.gd -- --seed=$SEED $flag 2>&1 | grep -aE "played|^FAIL|checks" | tr '\n' ' ')
    rm -f /tmp/chain_l8_ec.json /tmp/chain_l8_pieces.json /tmp/chain_l8_cards.json /tmp/chain_l8_pr.json
    b=$(EXPECT_DEED=$deed KEY_SEED=$SEED LEVEL=ch01_l8_b timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=$broute 2>&1 | grep -E "ROUTE|^FAIL|deed song_stone" | head -3 | tr '\n' ' ')
    echo "A(deed=$deed) -> B($broute): $a| $b | save: $(cat $DEEDS_PATH 2>/dev/null)"
    if ! echo "$a" | grep -q ", 0 failed" || ! echo "$b" | grep -q "failures=0"; then fail=1; fi
  done
done
exit $fail
