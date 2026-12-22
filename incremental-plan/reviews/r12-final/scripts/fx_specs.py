"""Write each fx case's io spec for run-fx.sh on a Pi. Usage: fx_specs.py <fx dir>
(after fx_arm32.py, which leaves its dump tool in <fx dir>/dump)."""
import os, subprocess, sys
OUT = sys.argv[1]
r = subprocess.run(["zig", "run", "dump.zig"], cwd=os.path.join(OUT, "dump"), capture_output=True, text=True)
os.makedirs(os.path.join(OUT, "specs"), exist_ok=True)
n = 0
for rec in (x.lstrip("\n") for x in r.stderr.split("\x1e") if x.strip()):
    idx, roc_file, skip, _w, _n, spec = rec.split("\x1f")
    name = f"{int(idx):03d}-{os.path.basename(roc_file)[:-4]}"
    if skip == "true":
        continue
    assert os.path.exists(os.path.join(OUT, name)), name
    with open(os.path.join(OUT, "specs", name + ".spec"), "w") as f:
        f.write(spec)
    n += 1
print(n, "specs")
