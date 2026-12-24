#!/usr/bin/env python3
"""Cross-check Lean Screener definitions against Python observables.

Samples: pilot regression set (N=6..12, chains/antichains/KR/random DAG
closures/layered) plus expanded set at N=32/64 (KR bipartite, layered
K=2/3/4/8, random DAG closures, sprinklings d=2..5), enabled by the DP
rank/height (proved equal to the naive recursion in Screener.lean).

Exact per-configuration comparisons: height, rel, links, dIntDefined,
base panel verdict, fIntNum, fIntDen.
Window comparisons (3.1 <= d_int <= 4.9): Lean inner bounds are claimed
sufficient and outer bounds necessary (see Screener.lean); we check
inner => Python window => outer, and count exact agreement.  A case
with inner != outer is in the explicit 1e-9 indeterminate band, not a
mismatch; a violated implication is a mismatch.
"""
import json, math, os, shutil, subprocess, sys, tempfile
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
# Self-contained in a clean checkout: observables + ensemble generators
# are vendored in reference_observables.py (see its header).
# SCREENING_SCRIPTS_DIR can point at a live screening-data-repo scripts/
# directory instead, in which case estimators.* is used; that replaces
# the reference implementation, so it is announced loudly.  CI/default
# uses the vendored copy.
_ext = os.environ.get("SCREENING_SCRIPTS_DIR")
if _ext:
    print(f"WARNING: SCREENING_SCRIPTS_DIR={_ext} set: using external "
          "estimators.py instead of vendored reference_observables.py; "
          "the reference implementation under comparison has been "
          "replaced", file=sys.stderr)
    sys.path.insert(0, _ext)
    from estimators import (observables, sprinkling, layered,  # noqa
                            kr_bipartite, random_dag)
else:
    from reference_observables import (observables, sprinkling, layered,  # noqa
                                       kr_bipartite, random_dag)

rng = np.random.default_rng(20261224)

def closure(A):
    A = A.copy(); n = len(A)
    for k in range(n):
        A |= A[:, [k]] & A[[k], :]
    np.fill_diagonal(A, False)
    return A

def pilot_samples():
    out = []
    for n in (6, 8, 10, 12):
        out.append((f"chain{n}", np.triu(np.ones((n, n), bool), 1)))
        out.append((f"antichain{n}", np.zeros((n, n), bool)))
        A = np.zeros((n, n), bool)
        A[:n//2, n//2:] = rng.random((n//2, n-n//2)) < 0.5
        out.append((f"kr{n}", A))
        for t, p in enumerate((0.05, 0.15, 0.4)):
            B = np.triu(rng.random((n, n)) < p, 1)
            out.append((f"dag{n}_{t}", closure(B)))
        A = np.zeros((n, n), bool)
        bounds = [round(i*n/4) for i in range(5)]
        for L in range(3):
            A[bounds[L]:bounds[L+1], bounds[L+1]:bounds[L+2]] = \
                rng.random((bounds[L+1]-bounds[L],
                            bounds[L+2]-bounds[L+1])) < 0.7
        out.append((f"layered{n}", closure(A)))
    return out

def expanded_samples():
    out = []
    for n in (32, 64):
        out.append((f"chain{n}", np.triu(np.ones((n, n), bool), 1)))
        out.append((f"antichain{n}", np.zeros((n, n), bool)))
        for p in (0.18, 0.5):
            for t in range(2):
                out.append((f"kr{n}_p{p}_{t}", kr_bipartite(n, p, rng)))
        for K in (2, 3, 4, 8):
            out.append((f"layered{n}_K{K}", layered(n, K)))
        for p in (0.01, 0.03, 0.1):
            for t in range(2):
                out.append((f"dag{n}_p{p}_{t}", random_dag(n, p, rng)))
        for d, reps in ((2, 2), (3, 2), (4, 3), (5, 2)):
            for t in range(reps):
                out.append((f"sprinkle{n}_d{d}_{t}", sprinkling(n, d, rng)))
    return out

PANEL = dict(hLo=3, hHi=10)  # link_frac in [0.4, 0.9], as in pilot

def py_fint(A):
    """Independent recomputation of f_int numerator/denominator/count,
    mirroring pilot.agg_f(max(4, N//16))."""
    N = len(A)
    M = A.astype(np.int32) @ A.astype(np.int32)
    num = den = cnt = 0
    ii, jj = np.where(A & (M >= max(4, N // 16)))
    for i, j in zip(ii, jj):
        inside = np.where(A[i] & A[:, j])[0]
        m = len(inside)
        if m >= 2:
            num += int(A[np.ix_(inside, inside)].sum())
            den += m * (m - 1) // 2
            cnt += 1
    return num, den, cnt

def py_row(name, A):
    o = observables(A)
    num, den, cnt = py_fint(A)
    lf = o["link_frac"]
    panel = bool(math.isfinite(o["d_int"])
                 and PANEL["hLo"] <= o["height"] <= PANEL["hHi"]
                 and math.isfinite(lf) and 0.4 <= lf <= 0.9)
    window = bool(math.isfinite(o["d_int"]) and 3.1 <= o["d_int"] <= 4.9)
    return dict(name=name, n=len(A), height=o["height"], rel=o["rel"],
                links=o["n1"], dIntDefined=bool(math.isfinite(o["d_int"])),
                d_int=(o["d_int"] if math.isfinite(o["d_int"]) else None),
                fIntNum=num, fIntDen=den, nIntervals=cnt,
                window=window, panel=panel, panelFull=bool(panel and window))

def main():
    ss = pilot_samples() + expanded_samples()
    rows, lean_cases = [], []
    for name, A in ss:
        n = len(A)
        rows.append(py_row(name, A))
        mask = 0
        for i in range(n):
            for j in range(n):
                if A[i, j]:
                    mask |= 1 << (i * n + j)
        lean_cases.append(
            f'  ("{name}", {{ n := {n}, rel := fun i j => '
            f'Nat.testBit {mask} (i * {n} + j) }})')
    lean_src = open(os.path.join(HERE, "Screener.lean")).read()
    check = lean_src + f'''
open Screener Causet
def panel : Panel := {{ hLo := 3, hHi := 10, lfLoNum := 2, lfLoDen := 5,
                        lfHiNum := 9, lfHiDen := 10 }}
def cases : List (String × Causet) := [
{",".join(chr(10)+c for c in lean_cases)}
]
def main : IO Unit := do
  for (name, c) in cases do
    IO.println s!"{{name}} {{heightDP c}} {{relCount c}} {{linkCount c}} {{dIntDefined c}} {{dIntWindowInner c}} {{dIntWindowOuter c}} {{panelPassDP c panel}} {{panelPassDInt c panel}} {{panelPassDIntOuter c panel}} {{fIntNum c}} {{fIntDen c}}"
'''
    lean = shutil.which(os.environ.get("LEAN", "lean"))
    if not lean:
        print("ERROR: lean executable not found on PATH "
              "(set $LEAN or put lean on PATH)", file=sys.stderr)
        sys.exit(2)
    with tempfile.TemporaryDirectory(prefix="lean-consistency-") as td:
        check_path = os.path.join(td, "Check.lean")
        with open(check_path, "w") as fh:
            fh.write(check)
        r = subprocess.run([lean, "--run", check_path],
                           capture_output=True, text=True, timeout=1800)
    if r.returncode != 0:
        print(r.stderr[-3000:]); sys.exit(1)
    lean_rows = {}
    for ln in r.stdout.strip().splitlines():
        f = ln.split()
        lean_rows[f[0]] = dict(
            height=int(f[1]), rel=int(f[2]), links=int(f[3]),
            dIntDefined=f[4] == "true", windowInner=f[5] == "true",
            windowOuter=f[6] == "true", panel=f[7] == "true",
            panelFull=f[8] == "true", panelFullOuter=f[9] == "true",
            fIntNum=int(f[10]), fIntDen=int(f[11]))
    exact_keys = ("height", "rel", "links", "dIntDefined", "panel",
                  "fIntNum", "fIntDen")
    bad, band, window_exact, panel_full_exact = [], [], 0, 0
    for row in rows:
        if row["name"] not in lean_rows:
            bad.append((row["name"], "missing_lean_row", True, False))
            continue
        lr = lean_rows[row["name"]]
        for k in exact_keys:
            if row[k] != lr[k]:
                bad.append((row["name"], k, row[k], lr[k]))
        # window: inner => python => outer
        if lr["windowInner"] and not row["window"]:
            bad.append((row["name"], "windowInner=>py", lr["windowInner"],
                        row["window"]))
        if row["window"] and not lr["windowOuter"]:
            bad.append((row["name"], "py=>windowOuter", row["window"],
                        lr["windowOuter"]))
        if lr["panelFull"] and not row["panelFull"]:
            bad.append((row["name"], "panelFull=>py", lr["panelFull"],
                        row["panelFull"]))
        if row["panelFull"] and not lr["panelFullOuter"]:
            bad.append((row["name"], "py=>panelFullOuter",
                        row["panelFull"], lr["panelFullOuter"]))
        if lr["windowInner"] == row["window"] == lr["windowOuter"]:
            window_exact += 1
        if lr["windowInner"] != lr["windowOuter"]:
            band.append(row["name"])
        if lr["panelFull"] == row["panelFull"] == lr["panelFullOuter"]:
            panel_full_exact += 1
    summary = dict(
        cases=len(rows),
        pilot_cases=28, expanded_cases=len(rows) - 28,
        exact_mismatches=bad,
        window_exact_agree=window_exact,
        panel_full_exact_agree=panel_full_exact,
        indeterminate_band_cases=band,
        dIntDefined_true=sum(r["dIntDefined"] for r in rows),
        window_true=sum(r["window"] for r in rows),
        panel_pass=sum(r["panel"] for r in rows),
        panel_full_pass=sum(r["panelFull"] for r in rows))
    out_path = os.path.join(HERE, "consistency.json")
    tmp = f"{out_path}.tmp{os.getpid()}"
    try:
        with open(tmp, "w") as fh:
            json.dump(dict(summary=summary, python=rows, lean=lean_rows),
                      fh, indent=1)
        os.replace(tmp, out_path)  # atomic: no torn consistency.json
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise
    print(json.dumps(summary, indent=1))
    if bad:
        print(f"MISMATCH: {len(bad)} exact/window mismatch(es); "
              "see consistency.json", file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()
