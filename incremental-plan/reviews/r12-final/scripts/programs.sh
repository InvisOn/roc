#!/bin/bash
# Builds the dev programs for the Pis with the native roc of <worktree>, and checks them under qemu.
# Usage: programs.sh <worktree> <bundle dir>
W=$1 B=$2; S=$(cd "$(dirname "$0")" && pwd); export PATH=$HOME/.local/opt/zig-0.17.1:$PATH; mkdir -p $B/int $B/logs; bad=0
R=$W/zig-out/bin/roc
fx() { python3 -I $S/fx_arm32.py $W $B/$1 $B/logs/$1-qemu.tsv $2 > $B/logs/$1.log 2>&1; rc=$?; python3 -I $S/fx_specs.py $B/$1 >> $B/logs/$1.log 2>&1 || rc=1; cp $S/run-fx.sh $B/$1/; echo "$1 rc=$rc $(grep -E '^\{' $B/logs/$1.log)"; return $rc; }
fx fx arm32musl || bad=1; fx fx-glibc arm32linux || bad=1
bash $S/extra_build.sh $W $B > $B/logs/extra-build.log 2>&1 || bad=1; tail -1 $B/logs/extra-build.log
bash $S/run-extra.sh $B/extra arm32musl qemu-arm-static -cpu cortex-a9 || bad=1
bash $S/run-extra.sh $B/extra arm32linux qemu-arm-static -cpu cortex-a9 -L /usr/arm-linux-gnueabihf || bad=1
cd $W; addr() { sed -E 's/0x[0-9a-f]+/0xADDRESS/g'; }
$R build --target=x64musl --opt=dev --output=$B/int/x64 test/int/app.roc > $B/logs/int-x64.log 2>&1 && $B/int/x64 > $B/int/x64musl.out || bad=1
for t in arm32musl arm32linux; do
  $R build --target=$t --opt=dev --output=$B/int/int_app_$t test/int/app.roc > $B/logs/int-$t.log 2>&1 || bad=1
  qemu-arm-static -cpu cortex-a9 -L /usr/arm-linux-gnueabihf $B/int/int_app_$t > $B/logs/int-$t.out && diff <(addr < $B/int/x64musl.out) <(addr < $B/logs/int-$t.out) && echo "int $t pass" || { echo "int $t FAIL"; bad=1; }
done
echo "programs done bad=$bad"
