#!/bin/bash
## The chain test (TASK_10): play the OLD part (A), then the NEW part (B) in the same save, as a player would.
##   A with its deed done -> B must show the root bridge; A without the deed -> B must still be finishable (stumps).
## Uses a scratch deeds file (DEEDS_PATH) so the real save is untouched. Usage: tests/chain_bot.sh [seed]
cd "$(dirname "$0")/.."
SEED=${1:-0}
export DEEDS_PATH=${DEEDS_PATH:-/tmp/deeds_chain.json}
unset DEEDS
fail=0
for deed in 1 0; do
  for broute in main lower upper hidden; do
    rm -f "$DEEDS_PATH"
    a=$(KEY_SEED=$SEED LEVEL=ch01_l1_a timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=main --deed=$deed 2>&1 | grep -E "ROUTE|^FAIL" | head -2 | tr '\n' ' ')
    b=$(EXPECT_DEED=$deed KEY_SEED=$SEED LEVEL=ch01_l1_b timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=$broute 2>&1 | grep -E "ROUTE|^FAIL|deed root_bridge" | head -3 | tr '\n' ' ')
    echo "A(deed=$deed) -> B($broute): $a| $b | save: $(cat $DEEDS_PATH 2>/dev/null)"
    if ! echo "$a" | grep -q "failures=0" || ! echo "$b" | grep -q "failures=0"; then fail=1; fi
  done
done
exit $fail
