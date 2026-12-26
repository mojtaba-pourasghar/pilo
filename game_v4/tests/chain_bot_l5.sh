#!/bin/bash
## Level 5: part A then part B in one save, with the V6 bots. Usage: tests/chain_bot_l5.sh [seed]
exec bash "$(dirname "$0")/chain_v6.sh" 5 "$@"
