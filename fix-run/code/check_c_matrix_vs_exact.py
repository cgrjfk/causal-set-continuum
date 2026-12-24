#!/usr/bin/env python3
"""Transition-matrix-level C-vs-exact check (layer 3, strengthened).

For each N in {3,4,5,6,7} and beta in {0, 0.3, 0.8}:
  * the production C code (fix.c, --mode addable --dump-matrix) emits the
    full sparse transition matrix over all naturally labelled posets,
    using its own compute() lists/counts/action and acceptance formulas;
  * exact.py independently enumerates the same state space and builds the
    same matrix from the mathematical definition;
  * every matrix entry is compared: identical state set, identical
    support (which entries are nonzero) in every row, and
    max |P_C - P_exact| over all entries.
No sampling is involved, so there is no statistical tolerance: agreement
is at floating-point rounding level.  The RNG and the accept/reject draw
in the sampler loop are not exercised by the dump mode; what is checked
is that the executed proposal lists, counts, action values, candidate
construction and Hastings acceptance probabilities coincide entry by
entry with the independently enumerated kernel at these N.

Negative control: the withdrawn closure-add ('orig') exact matrix at
N=5, beta=0 must differ from the C matrix by a large margin, showing the
comparison would have caught the original kernel error.

Both action dimensions are covered: BDG2 (--action 2) and BDG4
(--action 4), each against exact.py stats(dim=...) for the same dim.
Checks are explicit raises, not assert, so python -O cannot disable them.
"""
import csv, os, subprocess, sys, tempfile
from collections import defaultdict

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from exact import enumerate_posets, stats, build  # noqa: E402


def require(cond, msg):
    if not cond:
        raise AssertionError(msg)


def mask_of(F, N):
    m, p = 0, 0
    for i in range(N):
        for j in range(i + 1, N):
            if F[i] >> j & 1:
                m |= 1 << p
            p += 1
    return m


def exact_matrix(N, beta, mode="addable", dim=2):
    require(dim in (2, 4), f"dim must be 2 or 4, got {dim!r}")
    states = enumerate_posets(N)
    st = [stats(s, N, dim=dim) for s in states]
    trans, _, _ = build(states, st, N, mode, beta)
    masks = [mask_of(s, N) for s in states]
    mat = {}
    for k, d in enumerate(trans):
        mat[masks[k]] = {masks[g]: p for g, p in d.items() if p > 0}
    return mat


def c_matrix(exe, td, N, beta, dim=2):
    require(dim in (2, 4), f"dim must be 2 or 4, got {dim!r}")
    out = os.path.join(td, f"matrix_n{N}_b{beta}_dim{dim}.csv")
    r = subprocess.run([exe, "--n", str(N), "--beta", str(beta),
                        "--mode", "addable", "--action", str(dim),
                        "--dump-matrix", "--out", out],
                       capture_output=True, text=True, check=True)
    require("mode=2" in r.stderr, r.stderr)
    mat = defaultdict(dict)
    with open(out) as fh:
        for row in csv.DictReader(fh):
            src, dst, p = int(row["src"]), int(row["dst"]), float(row["prob"])
            require(dst not in mat[src], f"duplicate entry {(src, dst)}")
            mat[src][dst] = p
    return dict(mat)


def compare(cmat, emat, label):
    require(set(cmat) == set(emat), f"{label}: state sets differ")
    maxdiff, entries, offdiag, maxrowsum = 0.0, 0, 0, 0.0
    for src, erow in emat.items():
        crow = cmat[src]
        require(set(crow) == set(erow),
                f"{label}: support differs in row {src}: "
                f"C-only {sorted(set(crow) - set(erow))[:5]} "
                f"exact-only {sorted(set(erow) - set(crow))[:5]}")
        maxrowsum = max(maxrowsum, abs(sum(crow.values()) - 1.0))
        for dst, p in erow.items():
            entries += 1
            offdiag += dst != src
            maxdiff = max(maxdiff, abs(crow[dst] - p))
    return entries, offdiag, maxdiff, maxrowsum


def main():
    with tempfile.TemporaryDirectory() as td:
        exe = os.path.join(td, "fix")
        subprocess.run(["gcc", "-O2", "-o", exe,
                        os.path.join(here, "fix.c"), "-lm"], check=True)
        print(f"{'dim':>3} {'N':>2} {'beta':>5} {'states':>7} "
              f"{'entries':>8} {'off-diag':>8} {'max|dP|':>10} "
              f"{'max|rowsum-1|':>14}")
        worst = {}
        for dim in (2, 4):
            worst[dim] = 0.0
            for N in (3, 4, 5, 6, 7):
                for beta in (0.0, 0.3, 0.8):
                    emat = exact_matrix(N, beta, dim=dim)
                    cmat = c_matrix(exe, td, N, beta, dim=dim)
                    entries, offdiag, maxdiff, maxrowsum = compare(
                        cmat, emat, f"dim={dim} N={N} beta={beta}")
                    worst[dim] = max(worst[dim], maxdiff)
                    print(f"{dim:>3} {N:>2} {beta:>5} {len(emat):>7} "
                          f"{entries:>8} {offdiag:>8} {maxdiff:>10.3e} "
                          f"{maxrowsum:>14.3e}", flush=True)
                    require(maxdiff < 1e-12,
                            f"max|dP| too large: {maxdiff}")
                    require(maxrowsum < 1e-12,
                            f"row sum off: {maxrowsum}")
            # Negative control: withdrawn closure-add kernel must NOT match.
            emat_orig = exact_matrix(5, 0.0, mode="orig", dim=dim)
            cmat = c_matrix(exe, td, 5, 0.0, dim=dim)
            diffs = [abs(cmat[s].get(d, 0.0) - p)
                     for s, row in emat_orig.items() for d, p in row.items()]
            diffs += [p for s, row in cmat.items() for d, p in row.items()
                      if d not in emat_orig[s]]
            print(f"negative control (withdrawn orig vs C, dim={dim}, "
                  f"N=5, beta=0): max|dP| = {max(diffs):.4f} "
                  f"(must be large)")
            require(max(diffs) > 0.01,
                    f"negative control too small dim={dim}: {max(diffs)}")
        print("C-matrix-vs-exact PASS (worst max|dP| BDG2="
              f"{worst[2]:.3e} BDG4={worst[4]:.3e})")


if __name__ == "__main__":
    main()
