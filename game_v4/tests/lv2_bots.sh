#!/bin/bash
## TASK_13: the bots of level 2: A (4 ways x deed done / not done x 3 seeds), B (4 ways x deed / no deed x 3 seeds).
## Uses a scratch deeds file. Usage: tests/lv2_bots.sh [A|B|all]
cd "$(dirname "$0")/.."
export DEEDS_PATH=${DEEDS_PATH:-/tmp/deeds_lv2.json}
unset DEEDS
fail=0
what=${1:-all}
if [ "$what" = "A" ] || [ "$what" = "all" ]; then
  for deed in 1 0; do for route in main lower upper hidden; do for seed in 0 1 2; do
    rm -f "$DEEDS_PATH"
    r=$(KEY_SEED=$seed LEVEL=ch01_l2_a timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=$route --deed=$deed 2>&1 | grep -E "ROUTE|^FAIL" | head -3 | tr '\n' ' ')
    echo "A route=$route deed=$deed seed=$seed: $r"
    echo "$r" | grep -q "failures=0" || fail=1
  done; done; done
fi
if [ "$what" = "B" ] || [ "$what" = "all" ]; then
  for deed in 1 0; do for route in main lower upper hidden; do for seed in 0 1 2; do
    if [ $deed = 1 ]; then echo '{"bridge_wedges": true}' > "$DEEDS_PATH"; else rm -f "$DEEDS_PATH"; fi
    r=$(EXPECT_DEED=$deed KEY_SEED=$seed LEVEL=ch01_l2_b timeout 300 godot --headless --path . --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=$route 2>&1 | grep -E "ROUTE|^FAIL|deed bridge_wedges" | head -3 | tr '\n' ' ')
    echo "B route=$route deed=$deed seed=$seed: $r"
    echo "$r" | grep -q "failures=0" || fail=1
  done; done; done
fi
exit $fail
