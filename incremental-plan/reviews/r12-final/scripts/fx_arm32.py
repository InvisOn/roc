"""fx io-spec cases for arm32: build each with the native roc
(--target=arm32musl --opt=dev), run it under qemu on the CPU floor with the
host's own --test <io_spec> checker. Usage: fx_arm32.py <worktree> <out dir> <result tsv> <target> [opt level]"""
import os, subprocess, sys, shutil, time
from concurrent.futures import ThreadPoolExecutor

W, OUT, TSV, TARGET = sys.argv[1:5]
OPT = sys.argv[5] if len(sys.argv) > 5 else "dev"
HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(OUT, "logs"), exist_ok=True)
# Dump the spec list from the worktree's own fx_test_specs.zig.
tmp = os.path.join(OUT, "dump")
os.makedirs(tmp, exist_ok=True)
shutil.copy(os.path.join(W, "src/cli/test/fx_test_specs.zig"), tmp)
shutil.copy(os.path.join(HERE, "fx_dump.zig"), os.path.join(tmp, "dump.zig"))
r = subprocess.run(["zig", "run", "dump.zig"], cwd=tmp, capture_output=True, text=True)
recs = [x.lstrip("\n") for x in r.stderr.split("\x1e") if x.strip()]
specs = []
for rec in recs:
    idx, roc_file, skip, _skipwin, nbuild, io_spec = rec.split("\x1f")
    specs.append((int(idx), roc_file, skip == "true", int(nbuild), io_spec))
print(f"{len(specs)} fx specs", flush=True)
ROC = os.path.join(W, "zig-out/bin/roc")
Q = ["qemu-arm-static", "-cpu", "cortex-a9"] + (["-L", "/usr/arm-linux-gnueabihf"] if TARGET == "arm32linux" else [])

def one(s):
    idx, roc_file, skip, nbuild, io_spec = s
    name = f"{idx:03d}-{os.path.basename(roc_file)[:-4]}"
    exe = os.path.join(OUT, name)
    log = os.path.join(OUT, "logs", name + ".log")
    if skip:
        return (idx, roc_file, "skip", 0, 0)
    t0 = time.time()
    try:
        b = subprocess.run([ROC, "build", f"--target={TARGET}", f"--opt={OPT}", f"--output={exe}", roc_file],
                           cwd=W, capture_output=True, text=True, timeout=900)
    except subprocess.TimeoutExpired:
        return (idx, roc_file, "build-timeout", time.time() - t0, 0)
    bt = time.time() - t0
    with open(log, "w") as f:
        f.write(f"build rc={b.returncode}\n--stdout\n{b.stdout}\n--stderr\n{b.stderr}\n")
    if not os.path.exists(exe):
        return (idx, roc_file, "build-failed", bt, 0)
    t1 = time.time()
    try:
        p = subprocess.run(Q + [exe, "--test", io_spec], cwd=W, capture_output=True, text=True, timeout=300)
    except subprocess.TimeoutExpired:
        return (idx, roc_file, "timeout", bt, time.time() - t1)
    rt = time.time() - t1
    with open(log, "a") as f:
        f.write(f"run rc={p.returncode}\n--stdout\n{p.stdout[-20000:]}\n--stderr\n{p.stderr[-20000:]}\n")
    st = "pass" if p.returncode == 0 else ("crash" if p.returncode < 0 or p.returncode >= 128 else "fail")
    return (idx, roc_file, st, bt, rt)

with ThreadPoolExecutor(8) as ex:
    res = list(ex.map(one, specs))
with open(TSV, "w") as f:
    f.write("idx\troc_file\tstatus\tbuild_s\trun_s\n")
    for idx, rf, st, bt, rt in sorted(res):
        f.write(f"{idx}\t{rf}\t{st}\t{bt:.1f}\t{rt:.1f}\n")
counts = {}
for x in res:
    counts[x[2]] = counts.get(x[2], 0) + 1
print(counts)
for x in sorted(res):
    if x[2] not in ("pass", "skip"):
        print("NOT PASS", x)
sys.exit(0 if all(x[2] in ("pass", "skip") for x in res) else 1)
