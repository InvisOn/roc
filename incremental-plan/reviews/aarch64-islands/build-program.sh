#!/bin/bash
# usage: build-program.sh <fixed|unfixed> <functions> <lines> <memory cap, e.g. 20G>
# Builds the generated program with that Debug compiler, under the build lock and a memory cap.
# SHARED=1 skips taking the lock (only when a caller already holds it).
W=$HOME/repos/roc_arm32/.workspaces
O=$W/notes/incremental-plan/reviews/aarch64-islands
S=/tmp/islands
w=$1 nf=$2 lines=$3 cap=$4
src=$S/gen-$nf-$lines.roc
[ -f $src ] || python3 $W/notes/incremental-plan/reviews/rebased6-final/cr/A1-gen.py $nf $lines > $src
out=$S/out-$w-$nf-$lines
L=$O/program-$w-$nf-$lines.log
rm -f $out
export XDG_CACHE_HOME=$S/cache-$w; mkdir -p $XDG_CACHE_HOME
{ echo "compiler: $w $(git -C $W/islands-$w rev-parse HEAD) (Debug) sha256 $(sha256sum < $W/islands-$w/zig-out/bin/roc | cut -c1-16)"
  echo "source: A1-gen.py $nf $lines, $(stat -c %s $src) bytes, sha256 $(sha256sum < $src | cut -c1-16)"
  echo "cap: $cap; disk free: $(df -h --output=avail / | tail -1); mem available: $(free -h | awk '/Mem:/{print $7}')"
  echo "command: roc build --no-cache --opt=dev --target=arm64musl --output=<out> <source>"; } > $L
lock="flock $W/heavy-build.lock"; [ "${SHARED:-0}" = 1 ] && lock=
$lock systemd-run --user --scope -q -p MemoryMax=$cap -p MemorySwapMax=4G bash -c '
  echo "start: $(TZ=Pacific/Auckland date)"; echo "--- output"
  /usr/bin/time -v '"$W/islands-$w/zig-out/bin/roc build --no-cache --opt=dev --target=arm64musl --output=$out $src"'
  echo "--- exit $?"; echo "end: $(TZ=Pacific/Auckland date)"
  cg=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); echo "cgroup memory.peak: $(cat $cg/memory.peak)"; echo "cgroup memory.events: $(tr "\n" " " < $cg/memory.events)"' >> $L 2>&1
[ -f $out ] && { ls -l $out; sha256sum $out; } >> $L || echo "no output file" >> $L
cat $L
