#!/usr/bin/env python3
"""Direct C-vs-exact check: run the production C kernel (default mode, which
must be addable) at N=7 and compare second-half means with exact enumeration
values from exact.py (beta=0: <S>=-0.090036, <f>=0.423189;
beta=0.3: <S>=9.4366, <f>=0.5070). Statistical check, fixed seeds."""
import csv, os, subprocess, sys, tempfile
here = os.path.dirname(os.path.abspath(__file__))
exact = {0.0: (-0.090036, 0.423189), 0.3: (9.4366, 0.5070)}
def require(cond, msg):
    # explicit check, not assert: must survive python -O
    if not cond:
        raise AssertionError(msg)
with tempfile.TemporaryDirectory() as td:
    exe = os.path.join(td, "fix")
    subprocess.run(["gcc", "-O2", "-o", exe, os.path.join(here, "fix.c"), "-lm"], check=True)
    for beta, (es, ef) in exact.items():
        out = os.path.join(td, f"c_b{beta}.csv")
        # no --mode: verifies the C default is the corrected addable kernel
        r = subprocess.run([exe, "--n", "7", "--beta", str(beta), "--seed", "20261223",
                            "--proposals", "2000000", "--record-every", "100",
                            "--init", "empty", "--out", out],
                           capture_output=True, text=True, check=True)
        require("mode=2" in r.stderr,
                f"C default mode is not addable: {r.stderr.strip()}")
        with open(out) as fh:
            all_rows = list(csv.DictReader(fh))
        rows = all_rows[len(all_rows) // 2:]
        ms = sum(float(x["action"]) for x in rows) / len(rows)
        mf = sum(float(x["ordering_fraction"]) for x in rows) / len(rows)
        print(f"beta={beta} C <S>={ms:.4f} exact {es} | C <f>={mf:.4f} exact {ef}")
        require(abs(ms - es) < 0.25, f"<S> mismatch beta={beta}: {ms} vs {es}")
        require(abs(mf - ef) < 0.03, f"<f> mismatch beta={beta}: {mf} vs {ef}")
print("C-vs-exact PASS (default mode=addable)")
