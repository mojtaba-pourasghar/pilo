#!/bin/bash
## The chain test of level 1 (TASK_10, rewritten for TASK_24): play A «دزدیدن تخم» (the old world), then B «پیلو را نجات بده» (the new world) in the
## same save, as a player would, with the goal-driven robot tests/l1_bot.gd.
##   A with its deed (the nest) -> B's house starts one piece ahead (no sticks to fetch); A without it -> B is still finishable.
## The save is a throw-away folder shared by both parts (CHAIN_SAVE, tests/safe_save.gd). Usage: tests/chain_bot.sh
cd "$(dirname "$0")/.."
export OWNER_MENU=0                        # (Q170: robots never meet the owner's test menu)
G=${GODOT:-godot}
unset DEEDS
SAVE="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/Negahbanan-e Zaman v4/testsave_chain1"
fail=0
run() { CHAIN_SAVE=chain1 CHAIN_FRESH=$2 LEVEL=$1 timeout 400 $G --headless --path . --fixed-fps 60 -s res://tests/l1_bot.gd -- --quiet 2>&1 | grep -E "ROUTE DONE|^FAIL" | head -3 | cut -c1-90 | tr '\n' ' '; }
for deed in 1 0; do
  if [ "$deed" = 1 ]; then
    a=$(run ch01_l1_a 1); saved=$(cat "$SAVE/deeds.json" 2>/dev/null); b=$(run ch01_l1_b "")
  else
    a="(A skipped: no deed)"; saved=""; b=$(run ch01_l1_b 1)
  fi
  echo "A(deed=$deed) -> B: $a| $b | A left: $saved"
  if echo "$a$b" | grep -q "FAIL" || ! echo "$b" | grep -q "failures=0"; then fail=1; fi
  if [ "$deed" = 1 ] && ! echo "$a" | grep -q "failures=0"; then fail=1; fi
  if [ "$deed" = 1 ] && ! echo "$saved" | grep -q nest_built; then echo "FAIL the nest deed was not saved"; fail=1; fi
done
echo "chain_bot (l1): fail=$fail"
exit $fail
