#!/bin/bash
## The chain test of level 1 (TASK_10, rewritten for TASK_24): play A «دزدیدن تخم» (the old world), then B «پیلو را نجات بده» (the new world) in the
## same save, as a player would, with the goal-driven robot tests/l1_bot.gd.
##   A with its deed (the nest) -> B's house starts one piece ahead (no sticks to fetch); A without it -> B is still finishable.
## Uses a scratch deeds file (DEEDS_PATH) so the real save is untouched. Usage: tests/chain_bot.sh
cd "$(dirname "$0")/.."
G=${GODOT:-godot}
export DEEDS_PATH=${DEEDS_PATH:-/tmp/deeds_chain.json}
unset DEEDS
fail=0
for deed in 1 0; do
  rm -f "$DEEDS_PATH"
  if [ "$deed" = 1 ]; then
    a=$(LEVEL=ch01_l1_a timeout 400 $G --headless --path . --fixed-fps 60 -s res://tests/l1_bot.gd -- --quiet 2>&1 | grep -E "ROUTE DONE|^FAIL" | head -3 | tr '\n' ' ')
  else
    a="(A skipped: no deed)"
  fi
  b=$(LEVEL=ch01_l1_b timeout 400 $G --headless --path . --fixed-fps 60 -s res://tests/l1_bot.gd -- --quiet 2>&1 | grep -E "ROUTE DONE|^FAIL" | head -3 | tr '\n' ' ')
  echo "A(deed=$deed) -> B: $a| $b | save: $(cat $DEEDS_PATH 2>/dev/null)"
  if echo "$a$b" | grep -q "FAIL" || ! echo "$b" | grep -q "failures=0"; then fail=1; fi
  if [ "$deed" = 1 ] && ! echo "$a" | grep -q "failures=0"; then fail=1; fi
  if [ "$deed" = 1 ] && ! grep -q nest_built "$DEEDS_PATH" 2>/dev/null; then echo "FAIL the nest deed was not saved"; fail=1; fi
done
exit $fail
