#!/bin/bash
# The arm32 roc under qemu on the CPU floor: roc run, roc build and roc test of
# a headerless app. Usage: arm32_roc_headerless.sh <arm32 roc> <out dir>
RA=$1 O=$2
Q=(${QEMU-qemu-arm-static -cpu cortex-a9})
mkdir -p $O; cd $O || exit 2
cat > hello.roc <<'R'
main! = |args| {
    echo!("Hello from arm32: ${Str.join_with(args, ",")}")
    Ok({})
}

expect 1 + 1 == 2
R
cat > effectful.roc <<'R'
main! = |_| {
    echo!("hi")
    Ok({})
}

expect! {
    echo!("in test")
    1 + 1 == 2
}
R
fails=0
res() { echo "RESULT $1 $2"; [ "$2" = pass ] || fails=$((fails+1)); }
t() { local s=$(date +%s); "$@"; local rc=$?; echo "  ($(( $(date +%s)-s ))s, rc=$rc)" >&2; return $rc; }
echo "## roc run (dev, boxy)"
out=$(t "${Q[@]}" $RA run --no-cache --opt=dev hello.roc a b 2>run-dev.err); echo "$out"; cat run-dev.err | tail -5
[ "$out" = "Hello from arm32: a,b" ] && res run-dev pass || res run-dev fail
echo "## roc run (dev, --specialize=yes: shared-memory run)"
out=$(t "${Q[@]}" $RA run --no-cache --opt=dev --specialize=yes hello.roc a b 2>run-dev-yes.err); echo "$out"; tail -5 run-dev-yes.err
[ "$out" = "Hello from arm32: a,b" ] && res run-dev-specialized pass || res run-dev-specialized fail
echo "## roc run (interpreter)"
out=$(t "${Q[@]}" $RA run --no-cache --opt=interpreter hello.roc a b 2>run-interp.err); echo "$out"; tail -5 run-interp.err
[ "$out" = "Hello from arm32: a,b" ] && res run-interpreter pass || res run-interpreter fail
echo "## roc build (dev) and run the executable"
t "${Q[@]}" $RA build --no-cache --opt=dev --output=$O/hello-arm32 hello.roc > build.out 2>&1; rc=$?; tail -3 build.out
out=$("${Q[@]}" ./hello-arm32 x y z); echo "$out"
[ $rc -eq 0 ] && [ "$out" = "Hello from arm32: x,y,z" ] && res build-dev pass || res build-dev fail
echo "## roc build --target=arm32linux (dev) and run the static executable"
t "${Q[@]}" $RA build --no-cache --opt=dev --target=arm32linux --output=$O/hello-arm32linux hello.roc > build-linux.out 2>&1; rc=$?; tail -3 build-linux.out
out=$("${Q[@]}" ./hello-arm32linux q); echo "$out"
[ $rc -eq 0 ] && [ "$out" = "Hello from arm32: q" ] && res build-dev-arm32linux pass || res build-dev-arm32linux fail
echo "## roc test (dev): expect"
t "${Q[@]}" $RA test --no-cache --opt=dev hello.roc > test-dev.out 2>&1; rc=$?; tail -3 test-dev.out
[ $rc -eq 0 ] && grep -q "All (1) tests passed" test-dev.out && res test-dev pass || res test-dev fail
echo "## roc test (dev): expect! on the default platform"
t "${Q[@]}" $RA test --no-cache --opt=dev effectful.roc > test-effectful.out 2>&1; rc=$?; tail -5 test-effectful.out
[ $rc -eq 0 ] && grep -q "All (1) tests passed" test-effectful.out && res test-effectful pass || res test-effectful fail
echo "## roc test (interpreter): expect! on the default platform"
t "${Q[@]}" $RA test --no-cache --opt=interpreter effectful.roc > test-effectful-interp.out 2>&1; rc=$?; tail -5 test-effectful-interp.out
[ $rc -eq 0 ] && grep -q "All (1) tests passed" test-effectful-interp.out && res test-effectful-interpreter pass || res test-effectful-interpreter fail
echo "fails=$fails"
exit $fails
