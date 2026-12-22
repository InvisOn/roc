#!/bin/bash
# Build both Debug compilers, each in its own new worktree, one after the other, under the build lock.
W=$HOME/repos/roc_arm32/.workspaces
O=$W/notes/incremental-plan/reviews/aarch64-islands
export PATH=$HOME/.local/opt/zig-0.17.1:$HOME/.cargo/bin:$PATH RUSTUP_TOOLCHAIN=1.99.0
for w in fixed unfixed; do
  cd $W/islands-$w || exit 1
  L=$O/build-compiler-$w.log
  { echo "commit $(git rev-parse HEAD); changes: $(git status --short | wc -l)"; echo "waiting for the lock: $(TZ=Pacific/Auckland date)"; } > $L
  flock $W/heavy-build.lock systemd-run --user --scope -q -p MemoryMax=20G -p MemorySwapMax=4G \
    bash -c 'echo "start: $(TZ=Pacific/Auckland date)"; /usr/bin/time -v zig build roc --summary all; echo "exit $?"; echo "end: $(TZ=Pacific/Auckland date)"' >> $L 2>&1
  ls -l --time-style=full-iso zig-out/bin/roc >> $L 2>&1
  sha256sum zig-out/bin/roc >> $L 2>&1
  tail -3 $L
done
