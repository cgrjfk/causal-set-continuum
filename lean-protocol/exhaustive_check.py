#!/usr/bin/env python3
"""Exhaustive small-N cross-check: Lean Screener vs Python observables.

Enumerates *all* naturally labelled posets for N = 1..7 (relation only for
i < j, transitive; a configuration is a bitmask over the lexicographically
ordered pairs (i, j), i < j) and compares, configuration by configuration:

    height, rel, links, dIntDefined, panel verdict, fIntNum, fIntDen
    (+ the d_int window implications inner => Python window => outer)

Method
------
* Python side: masks are enumerated with numpy (transitivity = no triple
  i<j<k with ij, jk present and ik absent); fields come from the reference
  implementation `observables` vendored in reference_observables.py
  next to this script (verbatim from the screening pilot; the optional
  SCREENING_SCRIPTS_DIR override below replaces it with a live
  estimators.py and prints a warning when used), plus an independent
  recomputation of the f_int
  numerator/denominator mirroring pilot.agg_f(max(4, N//16)), as in
  check_consistency.py.  Panel: finite d_int, 3 <= height <= 10,
  0.4 <= link_frac <= 0.9.
* Lean side: a single generated program (Screener.lean + an appended main)
  independently enumerates the same masks, filters by its own transitivity
  check, and prints one line per valid configuration.  It is compiled to a
  native executable (lean -c, then leanc -O2) and run once -- no per-
  configuration process.  Height/panel use the DP versions heightDP /
  panelPassDP; equivalence with the naive definitions is *proved* in
  Screener.lean (heightDP_eq_height, panelPassDP_eq_panelPass).  The naive
  height/panelPass are also printed and checked against the DP values on
  every configuration as an empirical belt-and-braces check.
* The two enumerations must produce identical (N, mask) sequences; fields
  are then compared row by row.

Expected counts of naturally labelled posets (OEIS-style sequence, given in
the task): N=2..7 -> 2, 7, 40, 357, 4824, 96428 (N=1 -> 1).  Any deviation
is reported, not asserted away.

Note: for N <= 7 the number of intervals with interior >= max(4, N//16) = 4
is at most 3 (chain N=7), below the >= 5 needed for d_int to be defined, so
dIntDefined and the panel verdict are expected to be false everywhere here;
fIntNum/fIntDen are still compared exactly.  This check therefore validates
the counting/definedness machinery exhaustively at small N, not the
d_int-window numerics (see certificates.py and check_consistency.py).

Outputs exhaustive_results.json next to this script; prints a summary.
Exit code 0 iff counts match expectation and there are no mismatches.
"""
import json
import math
import os
import subprocess
import sys
import tempfile
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
# Self-contained in a clean checkout: reference_observables.py is vendored
# verbatim from the screening pilot (see its header).  SCREENING_SCRIPTS_DIR
# can point at a live screening-data-repo scripts/ directory instead, in
# which case estimators.observables (re-exporting pilot.observables) is
# used; the two must agree, and CI uses the vendored copy.
_ext = os.environ.get("SCREENING_SCRIPTS_DIR")
if _ext:
    print(f"WARNING: SCREENING_SCRIPTS_DIR={_ext} set: using external "
          "estimators.observables instead of vendored "
          "reference_observables.py; the reference implementation under "
          "comparison has been replaced", file=sys.stderr)
    sys.path.insert(0, _ext)
    from estimators import observables  # noqa: E402
else:
    from reference_observables import observables  # noqa: E402

EXPECTED = {1: 1, 2: 2, 3: 7, 4: 40, 5: 357, 6: 4824, 7: 96428}
NS = list(range(1, 8))
PANEL = dict(hLo=3, hHi=10, lfLo=0.4, lfHi=0.9)


def pairs_of(n):
    return [(i, j) for i in range(n) for j in range(i + 1, n)]


def valid_masks(n):
    """All masks over pairs_of(n) that are transitive, ascending."""
    pairs = pairs_of(n)
    pidx = {p: k for k, p in enumerate(pairs)}
    total = 1 << len(pairs)
    out = []
    chunk = 1 << 18
    for start in range(0, total, chunk):
        masks = np.arange(start, min(start + chunk, total), dtype=np.int64)
        bits = ((masks[:, None] >> np.arange(len(pairs))[None, :]) & 1).astype(bool)
        ok = np.ones(len(masks), dtype=bool)
        for i in range(n):
            for j in range(i + 1, n):
                for k in range(j + 1, n):
                    ok &= ~(bits[:, pidx[(i, j)]] & bits[:, pidx[(j, k)]]
                            & ~bits[:, pidx[(i, k)]])
        out.extend(int(m) for m in masks[ok])
    return out


def adjacency(n, mask, pairs):
    A = np.zeros((n, n), bool)
    for k, (i, j) in enumerate(pairs):
        if (mask >> k) & 1:
            A[i, j] = True
    return A


def py_fint(A):
    """f_int numerator/denominator/count, mirroring pilot.agg_f."""
    n = len(A)
    M = A.astype(np.int32) @ A.astype(np.int32)
    num = den = cnt = 0
    ii, jj = np.where(A & (M >= max(4, n // 16)))
    for i, j in zip(ii, jj):
        inside = np.where(A[i] & A[:, j])[0]
        m = len(inside)
        if m >= 2:
            num += int(A[np.ix_(inside, inside)].sum())
            den += m * (m - 1) // 2
            cnt += 1
    return num, den, cnt


def py_row(n, mask, pairs):
    A = adjacency(n, mask, pairs)
    o = observables(A)
    num, den, cnt = py_fint(A)
    lf = o["link_frac"]
    panel = bool(math.isfinite(o["d_int"])
                 and PANEL["hLo"] <= o["height"] <= PANEL["hHi"]
                 and math.isfinite(lf) and PANEL["lfLo"] <= lf <= PANEL["lfHi"])
    window = bool(math.isfinite(o["d_int"]) and 3.1 <= o["d_int"] <= 4.9)
    return dict(n=n, mask=mask, height=o["height"], rel=o["rel"],
                links=o["n1"], dIntDefined=bool(math.isfinite(o["d_int"])),
                panel=panel, window=window, fIntNum=num, fIntDen=den,
                nIntervals=cnt)


LEAN_MAIN = r'''

open Screener Causet
def panel : Panel := { hLo := 3, hHi := 10, lfLoNum := 2, lfLoDen := 5,
                        lfHiNum := 9, lfHiDen := 10 }
/-- Lexicographic pair index: pairs (0,1),(0,2),...,(0,n-1),(1,2),... -/
def pairIdx (n i j : Nat) : Nat :=
  i * (n - 1) - i * (i - 1) / 2 + (j - i - 1)
def causetOf (n mask : Nat) : Causet :=
  { n := n, rel := fun i j => decide (i < j) && Nat.testBit mask (pairIdx n i j) }
def transitive (c : Causet) : Bool :=
  (List.range c.n).all fun i => (List.range c.n).all fun j =>
    (List.range c.n).all fun k => !(c.rel i j && c.rel j k) || c.rel i k
def main : IO Unit := do
  for n in [1, 2, 3, 4, 5, 6, 7] do
    let p := n * (n - 1) / 2
    for mask in List.range (2 ^ p) do
      let c := causetOf n mask
      if transitive c then
        IO.println s!"{n} {mask} {heightDP c} {height c} {relCount c} {linkCount c} {dIntDefined c} {panelPassDP c panel} {panelPass c panel} {fIntNum c} {fIntDen c} {dIntWindowInner c} {dIntWindowOuter c}"
'''


def run_lean():
    """Compile Screener.lean + enumeration main natively; return rows+times."""
    import shutil
    lean_dir = os.environ.get("LEAN_BIN_DIR")
    if lean_dir:
        lean = os.path.join(lean_dir, "lean")
        leanc = os.path.join(lean_dir, "leanc")
    elif shutil.which("lean") and shutil.which("leanc"):
        lean, leanc = shutil.which("lean"), shutil.which("leanc")
    else:  # elan default install location (CI installs elan the same way)
        print("WARNING: lean/leanc not on PATH; falling back to "
              "~/.elan/bin", file=sys.stderr)
        lean_dir = os.path.expanduser("~/.elan/bin")
        lean = os.path.join(lean_dir, "lean")
        leanc = os.path.join(lean_dir, "leanc")
    src = open(os.path.join(HERE, "Screener.lean")).read() + LEAN_MAIN
    with tempfile.TemporaryDirectory(prefix="lean-exhaustive-") as td:
        lean_file = os.path.join(td, "Exhaustive.lean")
        c_file = os.path.join(td, "Exhaustive.c")
        exe = os.path.join(td, "exhaustive")
        open(lean_file, "w").write(src)
        t0 = time.time()
        for cmd in ([lean, f"--root={td}", "-c", c_file, lean_file],
                    [leanc, "-O2", "-o", exe, c_file]):
            r = subprocess.run(cmd, capture_output=True, text=True,
                               timeout=1800)
            if r.returncode != 0:
                raise RuntimeError(f"{cmd[0]} failed:\n{r.stderr[-3000:]}")
        t_compile = time.time() - t0
        t0 = time.time()
        r = subprocess.run([exe], capture_output=True, text=True,
                           timeout=1800)
        t_run = time.time() - t0
        if r.returncode != 0:
            raise RuntimeError(f"lean exhaustive run failed:\n{r.stderr[-3000:]}")
    rows = []
    for ln in r.stdout.splitlines():
        f = ln.split()
        rows.append(dict(
            n=int(f[0]), mask=int(f[1]), height=int(f[2]),
            heightNaive=int(f[3]), rel=int(f[4]), links=int(f[5]),
            dIntDefined=f[6] == "true", panel=f[7] == "true",
            panelNaive=f[8] == "true", fIntNum=int(f[9]),
            fIntDen=int(f[10]), windowInner=f[11] == "true",
            windowOuter=f[12] == "true"))
    ver = subprocess.run([lean, "--version"], capture_output=True,
                         text=True).stdout.strip()
    return rows, t_compile, t_run, ver


def main():
    t_start = time.time()
    per_n = {}
    py_rows = []
    t0 = time.time()
    for n in NS:
        pairs = pairs_of(n)
        masks = valid_masks(n)
        rows = [py_row(n, m, pairs) for m in masks]
        py_rows.extend(rows)
        per_n[n] = dict(
            count=len(masks), expected=EXPECTED[n],
            count_match=len(masks) == EXPECTED[n],
            dIntDefined_true=sum(r["dIntDefined"] for r in rows),
            panel_pass=sum(r["panel"] for r in rows),
            window_true=sum(r["window"] for r in rows),
            fIntDen_positive=sum(r["fIntDen"] > 0 for r in rows),
            max_nIntervals=max((r["nIntervals"] for r in rows), default=0),
            height_hist={str(h): sum(r["height"] == h for r in rows)
                         for h in sorted({r["height"] for r in rows})})
        print(f"N={n}: {len(masks)} posets (expected {EXPECTED[n]}, "
              f"match={len(masks) == EXPECTED[n]}), "
              f"dIntDefined={per_n[n]['dIntDefined_true']}, "
              f"panel={per_n[n]['panel_pass']}", flush=True)
    t_python = time.time() - t0

    lean_rows, t_compile, t_run, lean_ver = run_lean()
    print(f"Lean: {len(lean_rows)} rows, compile {t_compile:.1f}s, "
          f"run {t_run:.1f}s ({lean_ver})", flush=True)

    mismatches = []
    exact_keys = ("height", "rel", "links", "dIntDefined", "panel",
                  "fIntNum", "fIntDen")
    seq_match = [(r["n"], r["mask"]) for r in py_rows] == \
                [(r["n"], r["mask"]) for r in lean_rows]
    if not seq_match:
        mismatches.append(dict(kind="enumeration_sequence",
                               python_rows=len(py_rows),
                               lean_rows=len(lean_rows)))
    naive_dp_mismatch = 0
    window_band = 0
    for pr, lr in zip(py_rows, lean_rows):
        if (pr["n"], pr["mask"]) != (lr["n"], lr["mask"]):
            continue  # sequence mismatch already recorded
        for k in exact_keys:
            if pr[k] != lr[k]:
                mismatches.append(dict(n=pr["n"], mask=pr["mask"], field=k,
                                       python=pr[k], lean=lr[k]))
        if lr["heightNaive"] != lr["height"] or \
                lr["panelNaive"] != lr["panel"]:
            naive_dp_mismatch += 1
            mismatches.append(dict(n=pr["n"], mask=pr["mask"],
                                   field="naive_vs_dp",
                                   python=None, lean=lr))
        if lr["windowInner"] and not pr["window"]:
            mismatches.append(dict(n=pr["n"], mask=pr["mask"],
                                   field="windowInner=>py",
                                   python=pr["window"], lean=True))
        if pr["window"] and not lr["windowOuter"]:
            mismatches.append(dict(n=pr["n"], mask=pr["mask"],
                                   field="py=>windowOuter",
                                   python=True, lean=False))
        if lr["windowInner"] != lr["windowOuter"]:
            window_band += 1

    total = len(py_rows)
    summary = dict(
        ns=NS, per_n={str(n): per_n[n] for n in NS},
        total_configurations=total,
        lean_rows=len(lean_rows),
        enumeration_sequence_match=seq_match,
        exact_fields_compared=list(exact_keys),
        mismatch_count=len(mismatches),
        mismatch_examples=mismatches[:20],
        naive_vs_dp_mismatches=naive_dp_mismatch,
        window_indeterminate_band_cases=window_band,
        dIntDefined_true=sum(per_n[n]["dIntDefined_true"] for n in NS),
        panel_pass=sum(per_n[n]["panel_pass"] for n in NS),
        window_true=sum(per_n[n]["window_true"] for n in NS),
        agreement_rate=(1.0 if not mismatches and seq_match else
                        max(0.0, 1.0 - len(mismatches) / max(total, 1))),
        lean_version=lean_ver,
        timing_seconds=dict(python_enumeration_and_reference=t_python,
                            lean_compile=t_compile, lean_run=t_run,
                            total=time.time() - t_start),
        method=("Independent mask enumeration both sides; Python fields from "
                "estimators.observables + agg_f-mirroring fInt recomputation; "
                "Lean native-compiled batch program using heightDP/"
                "panelPassDP (proved equal to naive height/panelPass: "
                "heightDP_eq_height, panelPassDP_eq_panelPass), naive "
                "values also emitted and compared."))
    out_path = os.path.join(HERE, "exhaustive_results.json")
    tmp = f"{out_path}.tmp{os.getpid()}"
    try:
        with open(tmp, "w") as fh:
            json.dump(summary, fh, indent=1)
        os.replace(tmp, out_path)  # atomic
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise
    print(json.dumps({k: summary[k] for k in
                      ("total_configurations", "lean_rows",
                       "enumeration_sequence_match", "mismatch_count",
                       "naive_vs_dp_mismatches",
                       "window_indeterminate_band_cases",
                       "dIntDefined_true", "panel_pass", "window_true",
                       "agreement_rate", "timing_seconds")}, indent=1))
    ok = seq_match and not mismatches and \
        all(per_n[n]["count_match"] for n in NS)
    print("OK" if ok else "MISMATCHES FOUND (see exhaustive_results.json)")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
