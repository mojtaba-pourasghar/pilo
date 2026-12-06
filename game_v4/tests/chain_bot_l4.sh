#!/bin/bash
## TASK_23: the chain of level 4: play the OLD part (A, main way) then the NEW part (B) in the same save, as a player would.
##   A with the glyph order done -> B carves the order above the marks; A without -> B has plain marks (the fox lights the next) and is still finishable.
## Scratch deeds file (DEEDS_PATH). Usage: tests/chain_bot_l4.sh [seed]
cd "$(dirname "$0")/.."
SEED=${1:-0}
export DEEDS_PATH=${DEEDS_PATH:-/tmp/deeds_chain_l4.json}
unset DEEDS
fail=0
for deed in 1 0; do
  for broute in main lower upper hidden; do
    rm -f "$DEEDS_PATH"
    a=$(KEY_SEED=$SEED LEVEL=ch01_l4_a timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=main --deed=$deed 2>&1 | grep -E "ROUTE|^FAIL" | head -2 | tr '\n' ' ')
    b=$(EXPECT_DEED=$deed KEY_SEED=$SEED LEVEL=ch01_l4_b timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=$broute 2>&1 | grep -E "ROUTE|^FAIL|deed glyph_order" | head -3 | tr '\n' ' ')
    echo "A(deed=$deed) -> B($broute): $a| $b | save: $(cat $DEEDS_PATH 2>/dev/null)"
    if ! echo "$a" | grep -q "failures=0" || ! echo "$b" | grep -q "failures=0"; then fail=1; fi
  done
done
exit $fail
