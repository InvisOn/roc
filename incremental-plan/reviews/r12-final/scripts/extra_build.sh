#!/bin/bash
# fx-open apps and headerless apps for both arm32 targets, each with the
# exit status and stdout of its x64musl build as the expected result.
# Usage: extra_build.sh <worktree> <bundle dir> [opt level] [dir name]
W=$1 B=$2 OPT=${3:-dev} X=${4:-extra}; R=$W/zig-out/bin/roc; bad=0
mkdir -p $B/$X/src; cd $W || exit 2
printf 'main! = |args| {\n    echo!("Hello from arm32: ${Str.join_with(args, ",")}")\n    Ok({})\n}\n' > $B/$X/src/hello.roc
# The fx-open apps that run to completion with no input or arguments.
FXOPEN="app method_on_platform_args issue_9963_hosted_try_question_mark issue_11097_bare_and_wrapped_try_runtime issue_11626_polymorphic_try issue_11469_higher_order_try_error_row issue_11621_recursive_try issue_11723_dead_literal_read_after_question issue_11767_nominal_match_after_flex_dispatch issue_11764_same_name_method_relations issue_10270_named_map_err_closure hosted_channels_declared"
mkdir -p $B/$X/arm32musl $B/$X/arm32linux
FILES=($(for a in $FXOPEN; do echo test/fx-open/$a.roc; done) test/echo/issue_10492_build_args.roc test/echo/runtime_float_libcalls.roc $B/$X/src/hello.roc)
for f in "${FILES[@]}"; do
  n=$(basename $f .roc); case $f in test/fx-open/*) n=fxopen-$n;; test/int/*) n=int-$n;; test/simd/*) n=simd-$n;; test/fx/*) n=fx-$n;; *) n=headerless-$n;; esac
  $R build --no-cache --opt=$OPT --target=x64musl --output=$B/$X/$n-x64 $f > $B/$X/$n-x64.build.log 2>&1 || { echo "NATIVE-BUILD-FAIL $n"; bad=1; continue; }
  (cd $W && timeout 300 $B/$X/$n-x64 <<<3 > $B/$X/$n.exp.raw 2>/dev/null; echo $? > $B/$X/$n.rc)
  sed "s#$B/$X/$n-x64#EXE#g" $B/$X/$n.exp.raw > $B/$X/$n.exp
  for T in arm32musl arm32linux; do
    $R build --no-cache --opt=$OPT --target=$T --output=$B/$X/$T/$n $f > $B/$X/$n-$T.build.log 2>&1 || { echo "BUILD-FAIL $n $T"; bad=1; }
  done
done
echo "built $(ls $B/$X/arm32musl | wc -l) arm32musl, $(ls $B/$X/arm32linux | wc -l) arm32linux"; exit $bad
