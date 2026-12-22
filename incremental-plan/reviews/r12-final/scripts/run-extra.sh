#!/bin/bash
# Run the extra apps for one target and compare exit status and masked stdout
# with the x64musl build's. Usage: run-extra.sh <extra dir> <target> [launcher...]
X=$1 T=$2; shift 2; pass=0 fail=0
for e in $X/$T/*; do n=$(basename $e)
  timeout 300 "$@" $e <<<3 > $X/$n-$T.out 2> $X/$n-$T.err; rc=$?
  if [ $rc = "$(cat $X/$n.rc)" ] && diff -q <(sed -E "s#$e#EXE#g; s/0x[0-9a-f]+/0xADDR/g" $X/$n-$T.out) <(sed -E 's/0x[0-9a-f]+/0xADDR/g' $X/$n.exp) >/dev/null
  then pass=$((pass+1)); else echo "FAIL $n $T rc=$rc expected=$(cat $X/$n.rc)"; fail=$((fail+1)); fi
done
echo "$T pass=$pass fail=$fail"; [ $fail -eq 0 ]
