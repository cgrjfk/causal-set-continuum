#!/usr/bin/env python3
"""Reference Python observables for the screener agreement checks.

Vendored verbatim (mm_f, d_mm, observables, and the calibration-ensemble
generators sprinkling/layered/kr_bipartite/random_dag) from the screening pilot
implementation (causal-set-screening-data repository, scripts/pilot.py,
2026-12-24) so that exhaustive_check.py is self-contained in a clean
checkout / CI.  Do not edit independently: any change here must be made
in the pilot implementation first and re-vendored, or the agreement
check stops comparing against the reference it claims to compare with.
"""
import math

import numpy as np

def mm_f(d):
    return math.gamma(d + 1) * math.gamma(d / 2) / (2 * math.gamma(1.5 * d))

def d_mm(f):
    if f <= 0: return float("nan")
    if f >= mm_f(1.0): return 1.0
    lo, hi = 1.0, 12.0
    if f <= mm_f(hi): return hi
    for _ in range(60):
        mid = 0.5 * (lo + hi)
        if mm_f(mid) > f: lo = mid
        else: hi = mid
    return 0.5 * (lo + hi)

def observables(A):
    """A: bool adjacency, A[i,j]=True iff i precedes j (i<j labels)."""
    N = A.shape[0]
    rel = int(A.sum())
    f = 2.0 * rel / (N * (N - 1)) if N > 1 else 0.0
    M = A.astype(np.int32) @ A.astype(np.int32)  # interior counts
    nk = [int(((M == k) & A).sum()) for k in range(4)]
    rank = np.ones(N, dtype=int)
    for j in range(N):
        prev = np.where(A[:, j])[0]
        if len(prev): rank[j] = 1 + rank[prev].max()
    height = int(rank.max())
    width = int(max((rank == r).sum() for r in range(1, height + 1)))
    def agg_f(mmin):
        num = den = 0; cnt = 0
        ii, jj = np.where(A & (M >= mmin))
        for i, j in zip(ii, jj):
            inside = np.where(A[i] & A[:, j])[0]
            m = len(inside)
            if m >= 2:
                num += int(A[np.ix_(inside, inside)].sum())
                den += m * (m - 1) // 2
                cnt += 1
        if cnt < 5 or den == 0: return float("nan"), cnt
        return num / den, cnt
    f_int, n_int = agg_f(max(4, N // 16))
    f_long, n_long = agg_f(max(8, N // 8))
    return dict(
        N=N, rel=rel, f=f, d_mm=d_mm(f),
        d_int=d_mm(f_int) if f_int == f_int else float("nan"),
        height=height, width=width, width_frac=width / N,
        link_frac=(nk[0] / rel if rel else float("nan")),
        n1=nk[0], n2=nk[1], n3=nk[2], n4=nk[3],
        a1=(nk[0] / rel if rel else float("nan")),
        a2=(nk[1] / rel if rel else float("nan")),
        a3=(nk[2] / rel if rel else float("nan")),
        a4=(nk[3] / rel if rel else float("nan")),
        nonlocal_=(f_long - f) if f_long == f_long else float("nan"),
        n_intervals=n_int,
    )

OBS_KEYS = ["f", "d_mm", "d_int", "height", "width_frac", "link_frac", "nonlocal_"]


# ---------- calibration ensembles (vendored verbatim from pilot.py) ----------
def sprinkling(N, d, rng):
    u = rng.random(N)
    s = 1 - (1 - u) ** (1.0 / d)          # |t|
    t = s * rng.choice([-1, 1], size=N)
    R = 1 - s
    if d == 2:
        x = (rng.random(N) * 2 - 1)[:, None] * R[:, None]
    else:
        g = rng.normal(size=(N, d - 1))
        g /= np.linalg.norm(g, axis=1, keepdims=True)
        x = g * (R * rng.random(N) ** (1.0 / (d - 1)))[:, None]
    order = np.argsort(t)
    t, x = t[order], x[order]
    dt = t[None, :] - t[:, None]
    dx2 = ((x[None, :, :] - x[:, None, :]) ** 2).sum(axis=2)
    A = (dt > 0) & (dt ** 2 > dx2)
    return np.triu(A, 1)

def layered(N, K):
    bounds = [round(i * N / K) for i in range(K + 1)]
    layer = np.zeros(N, dtype=int)
    for k in range(K): layer[bounds[k]:bounds[k + 1]] = k
    return np.triu(layer[:, None] < layer[None, :], 1)

def kr_bipartite(N, p, rng):
    A = np.zeros((N, N), dtype=bool)
    h = N // 2
    A[:h, h:] = rng.random((h, N - h)) < p
    return A

def random_dag(N, p, rng):
    A = np.triu(rng.random((N, N)) < p, 1)
    # transitive closure, labels are topological
    for i in range(N - 2, -1, -1):
        js = np.where(A[i])[0]
        if len(js): A[i] |= A[js].any(axis=0)
    return np.triu(A, 1)
