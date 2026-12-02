#!/bin/bash
## TASK_13b: the camera metrics (blind landings, frames off screen) of every way of level 2, under xvfb at 1280x720.
## Usage: tests/cam_matrix.sh A|B   (prints one line per way)
cd "$(dirname "$0")/.."
L=$1
for route in main lower upper hidden; do
  f=/tmp/dd_cam_$L_$route.json; rm -f $f
  r=$(DEEDS_PATH=$f KEY_SEED=0 LEVEL=ch01_l2_$(echo $L | tr A-Z a-z) timeout 280 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --fixed-fps 60 -s res://tests/play_bot.gd -- --quiet --route=$route 2>&1 | grep -E "ROUTE|camera zoom|BLIND|OFFSCREEN" | tr '\n' ' ')
  echo "$L $route: $r"
done
