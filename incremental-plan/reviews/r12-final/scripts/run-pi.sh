#!/bin/bash
# The runs on one Pi, from ~/arm32-final: phase/ (binaries), repo/ (the source at the tested commit).
# Usage: run-pi.sh <fx timeout s> <small units at once> <large units at once> <eval threads> <eval timeout ms> <side by side: 1|0>
FXT=$1 US=$2 UL=$3 ET=$4 EMS=$5 SIDE=$6
B=$HOME/arm32-final P=$B/phase O=$B/results; mkdir -p $O; cd $B/repo || exit 2
export ROC_CACHE_DIR=$B/cache
res() { printf '%s\t%s\t%s\n' "$(date +%H:%M:%S)" "$1" "$2" >> $O/results.tsv; }
addr() { sed -E 's/0x[0-9a-f]+/0xADDRESS/g'; }
res start "kernel=$(uname -r) page=$(getconf PAGESIZE)"
dmesg > $O/dmesg-before.txt 2>&1
eval_run() { until [ -e $P/eval.ready ]; do sleep 5; done; $P/eval-test-runner --threads $ET --timeout $EMS --verbose > $O/eval.log 2>&1; rc=$?; res eval "rc=$rc $(grep -E '^[0-9]+ passed' $O/eval.log | tail -1)"; }
one() { n=$1; shift; "$@" > $HOME/arm32-final/results/unit-$n.log 2>&1 < /dev/null; rc=$?
  printf '%s\trc=%s\t%s\n' "$n" $rc "$(grep -aE 'passed|skipped|failed' $HOME/arm32-final/results/unit-$n.log | tail -1 | cut -c1-120)" >> $HOME/arm32-final/results/units.tsv; }
export -f one
rest() {
  for v in "int-musl int_app_arm32musl" "int-glibc int_app_arm32linux"; do set -- $v
    $P/int/$2 > $O/$1.out 2>&1; rc=$?
    [ $rc -eq 0 ] && diff <(addr < $P/int/x64musl.out) <(addr < $O/$1.out) > $O/$1.diff && res $1 pass || res $1 "FAIL rc=$rc"; done
  bash $P/run-extra.sh $P/extra arm32musl > $O/extra-musl.log 2>&1; res extra-musl "$(tail -1 $O/extra-musl.log)"
  bash $P/run-extra.sh $P/extra arm32linux > $O/extra-glibc.log 2>&1; res extra-glibc "$(tail -1 $O/extra-glibc.log)"
  for d in fx fx-glibc; do (cd $P/$d && sh ./run-fx.sh $FXT > $O/$d.tsv 2>&1); res $d "$(tail -1 $O/$d.tsv)"; done
  R=$P/roc
  $R version > $O/roc-version.out 2>&1; res roc-version "rc=$? $(cat $O/roc-version.out)"
  $R check --no-cache test/complex_package/main.roc > $O/roc-check.out 2>&1; res roc-check "rc=$? $(tail -1 $O/roc-check.out)"
  for o in dev interpreter; do $R test --no-cache --verbose --opt=$o test/complex_package/main.roc > $O/roc-test-$o.out 2>&1; res roc-test-$o "rc=$? $(grep -E 'passed' $O/roc-test-$o.out | tail -1)"; done
  for t in arm32musl arm32linux; do
    $R build --no-cache --target=$t --output=$O/int-$t test/int/app.roc > $O/roc-build-$t.log 2>&1 && $O/int-$t > $O/roc-int-$t.out 2>&1 && diff <(addr < $P/int/x64musl.out) <(addr < $O/roc-int-$t.out) > $O/roc-int-$t.diff && res roc-build-int-$t pass || res roc-build-int-$t FAIL; done
  $R --no-cache test/int/app.roc > $O/roc-run-int.out 2> $O/roc-run-int.err; rc=$?
  [ $rc -eq 0 ] && diff <(addr < $P/int/x64musl.out) <(addr < $O/roc-run-int.out) > $O/roc-run-int.diff && res roc-run-int pass || res roc-run-int "FAIL rc=$rc"
  for sp in no yes; do $R test --no-cache --opt=dev --specialize=$sp test/fx-open/effectful_expects.roc > $O/roc-expects-$sp.out 2>&1; res roc-effectful-expects-$sp "rc=$? $(grep -F 'tests passed' $O/roc-expects-$sp.out | tail -1)"; done
  for o in size speed; do $R build --no-cache --opt=$o --output=$O/refused-$o test/int/app.roc > $O/refuse-$o.log 2>&1; rc=$?; [ $rc -ne 0 ] && [ ! -e $O/refused-$o ] && res roc-refuses-$o "pass rc=$rc" || res roc-refuses-$o "FAIL rc=$rc"; done
  QEMU= bash $P/roc_headerless.sh $R $O/headerless > $O/roc-headerless.log 2>&1; res roc-headerless "$(tail -1 $O/roc-headerless.log) of $(grep -c '^RESULT' $O/roc-headerless.log)"
  : > $O/units.tsv
  for k in "small $US" "large $UL"; do set -- $k; grep "^$1 " $P/commands.txt | cut -d' ' -f2- | xargs -P $2 -I{} bash -c 'one {}'; done
  res units "$(wc -l < $O/units.tsv) of $(wc -l < $P/commands.txt) suites, not rc=0: $(grep -vc 'rc=0' $O/units.tsv)"
}
if [ "$SIDE" = 1 ]; then eval_run & rest; wait; else rest; eval_run; fi
dmesg > $O/dmesg-after.txt 2>&1; diff $O/dmesg-before.txt $O/dmesg-after.txt | grep '^>' > $O/dmesg-new.txt; res dmesg-new-lines "$(wc -l < $O/dmesg-new.txt)"
res done ""
