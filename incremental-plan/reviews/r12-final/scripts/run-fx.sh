#!/bin/sh
# Phase B: run every fx binary with its io spec (the host's own --test checker).
# Usage: run-fx.sh [timeout seconds per case, default 300]. Run from this directory.
T=${1:-300}
pass=0; fail=0
for s in specs/*.spec; do
  n=$(basename "$s" .spec)
  timeout "$T" ./"$n" --test "$(cat "$s")" > "out-$n.log" 2>&1; rc=$?
  if [ $rc -eq 0 ]; then st=pass; pass=$((pass+1)); elif [ $rc -eq 124 ]; then st=timeout; fail=$((fail+1)); else st="fail rc=$rc"; fail=$((fail+1)); fi
  printf '%s\t%s\n' "$n" "$st"
done
echo "pass=$pass notpass=$fail"
