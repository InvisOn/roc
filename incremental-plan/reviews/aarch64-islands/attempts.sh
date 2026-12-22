#!/bin/bash
# Try sizes on the unfixed compiler until one fails, then build that one with the fixed compiler.
O=$HOME/repos/roc_arm32/.workspaces/notes/incremental-plan/reviews/aarch64-islands
for lines in "$@"; do
  $O/build-program.sh unfixed 6 $lines 22G > /dev/null
  L=$O/program-unfixed-6-$lines.log
  echo "$(TZ=Pacific/Auckland date +%H:%M) unfixed 6x$lines: $(grep -E '^--- exit|oom_kill [1-9]' $L | tr '\n' ' ')"
  if ! grep -q "^--- exit 0" $L; then
    grep -q "cannot reach its veneer" $L || { echo "failed for another reason, stopping"; exit 1; }
    $O/build-program.sh fixed 6 $lines 22G > /dev/null
    echo "$(TZ=Pacific/Auckland date +%H:%M) fixed 6x$lines: $(grep -E '^--- exit|oom_kill [1-9]' $O/program-fixed-6-$lines.log | tr '\n' ' ')"
    exit 0
  fi
done
echo "no size failed"
