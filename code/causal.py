"""Intrinsic observables, sprinklings, layered controls for causal-set benchmark.

Relation matrix R: bool array, R[i, j] = True iff i precedes j (strict order).
All panel observables are relabeling-invariant functions of R.
"""
import numpy as np
from scipy.optimize import brentq
from scipy.special import gammaln

MASTER_SEED = 20261212


def mm_f(d):
    """Myrheim-Meyer ordering fraction for dimension d."""
    return np.exp(gammaln(d + 1) + gammaln(d / 2) - np.log(2) - gammaln(1.5 * d))


def mm_dimension(f):
    """Invert mm_f. f in (0,1); returns d in [0.01, 1000]."""
    if not np.isfinite(f) or f <= 0:
        return np.nan
    if f >= 1:
        return 0.01
    lo, hi = np.log(0.01), np.log(1000.0)
    # mm_f decreasing in d
    g = lambda ld: mm_f(np.exp(ld)) - f
    if g(lo) < 0:
        return 0.01
    if g(hi) > 0:
        return 1000.0
    return float(np.exp(brentq(g, lo, hi, xtol=1e-10)))


def sprinkling(d, N, rng):
    """Iid uniform points in Alexandrov diamond (-1/2,0)..(+1/2,0), Minkowski d.

    Conditioned-on-N faithful sprinkling. Returns relation matrix, points sorted
    by time (so index order is a topological order)."""
    pts = []
    got = 0
    while got < N:
        m = max(4 * (N - got), 1024)
        t = rng.uniform(-0.5, 0.5, size=m)
        if d == 2:
            x = rng.uniform(-0.5, 0.5, size=(m, 1))
        else:
            x = rng.uniform(-0.5, 0.5, size=(m, d - 1))
        r = np.sqrt(np.sum(x * x, axis=1))
        ok = r <= (0.5 - np.abs(t))
        cand = np.column_stack([t[ok], x[ok]])
        pts.append(cand)
        got += len(cand)
    P = np.vstack(pts)[:N]
    P = P[np.argsort(P[:, 0], kind="stable")]
    return relation_from_coords(P), P


def relation_from_coords(P):
    t = P[:, 0]
    X = P[:, 1:]
    dt = t[None, :] - t[:, None]  # dt[i,j] = t_j - t_i
    # squared spatial distance via Gram matrix
    sq = np.sum(X * X, axis=1)
    d2 = sq[:, None] + sq[None, :] - 2.0 * (X @ X.T)
    np.maximum(d2, 0, out=d2)
    R = (dt > 0) & (dt * dt >= d2)
    np.fill_diagonal(R, False)
    return R


def layered(N, K, rng, unbalanced=False):
    """Complete multipartite layered poset. x<y iff layer(x)<layer(y)."""
    if unbalanced:
        assert K == 8
        w = np.array([8, 4, 2, 1, 1, 2, 4, 8], dtype=float)
        layer = rng.choice(K, size=N, p=w / w.sum())
    else:
        sizes = np.full(K, N // K)
        sizes[: N % K] += 1
        layer = np.repeat(np.arange(K), sizes)
        rng.shuffle(layer)
    order = np.argsort(layer, kind="stable")
    layer = layer[order]
    R = layer[:, None] < layer[None, :]
    return R, layer


def interval_counts(R):
    """Interior count matrix M[i,j] = #{k: i<k<j} for related pairs, else -1-ish.

    Returns (M, related_mask). M computed for all i,j via R@R."""
    Rf = R.astype(np.float32)
    M = np.rint(Rf @ Rf).astype(np.int64)
    return M, R


def action_bdg(R, dim=2):
    """BDG action from interval abundances. dim=2 or 4 formula."""
    N = R.shape[0]
    M, rel = interval_counts(R)
    m = M[rel]
    Nk = [int(np.sum(m == k)) for k in range(4)]  # interior 0,1,2,3
    if dim == 2:
        S = N - 2 * Nk[0] + 4 * Nk[1] - 2 * Nk[2]
    elif dim == 4:
        S = N - Nk[0] + 9 * Nk[1] - 16 * Nk[2] + 8 * Nk[3]
    else:
        raise ValueError(dim)
    return float(S), Nk


def height_ranks(R):
    """rank[i] = length of longest chain ending at i (1-based). Intrinsic."""
    N = R.shape[0]
    past = R.sum(axis=0)
    order = np.argsort(past, kind="stable")  # topological: past size increases
    rank = np.ones(N, dtype=np.int64)
    Ro = R[np.ix_(order, order)]
    ro = np.ones(N, dtype=np.int64)
    for j in range(N):
        preds = Ro[:j, j]
        if preds.any():
            ro[j] = 1 + ro[:j][preds].max()
    rank[order] = ro
    return rank


def _aggregate_interval_f(R, M, min_m, R3=None):
    """Aggregate ordering fraction inside intervals with interior >= min_m."""
    mask = R & (M >= min_m)
    n_int = int(mask.sum())
    if n_int < 10:
        return np.nan, n_int
    if R3 is None:
        Rf = R.astype(np.float32)
        R3 = np.rint((Rf @ Rf) @ Rf).astype(np.int64)  # chains i<a<b<j
    chains = int(R3[mask].sum())
    m = M[mask].astype(float)
    denom = np.sum(m * (m - 1) / 2.0)
    if denom <= 0:
        return np.nan, n_int
    return chains / denom, n_int


def panel(R):
    """Full observable panel (protocol section 1). Returns dict of floats."""
    N = R.shape[0]
    M, rel = interval_counts(R)
    n_rel = int(rel.sum())
    f = 2.0 * n_rel / (N * (N - 1)) if N > 1 else np.nan
    m = M[rel].astype(float) if n_rel else np.array([])
    out = {"N": N, "n_related": n_rel, "ordering_fraction": f,
           "d_mm": mm_dimension(f) if 0 < f < 1 else np.nan}
    if n_rel:
        for k in range(4):
            out[f"a{k}"] = float(np.mean(m == k))
        out["link_fraction"] = out["a0"]
        out["m1"] = float(np.mean(m / N))
        out["m2"] = float(np.mean((m / N) ** 2))
        out["mean_interval_frac"] = float(np.mean((m + 2) / N))
    else:
        for k in range(4):
            out[f"a{k}"] = np.nan
        out["link_fraction"] = np.nan
        out["m1"] = out["m2"] = out["mean_interval_frac"] = np.nan
    S2, Nk = action_bdg_from_counts(N, m, dim=2)
    S4, _ = action_bdg_from_counts(N, m, dim=4)
    out["action_bdg2"] = S2
    out["action_bdg2_density"] = S2 / N
    out["action_bdg4"] = S4
    out["action_bdg4_density"] = S4 / N
    # Deprecated alias, BDG2 only -- do not use in new code; the bare name
    # hid which action dimension the density referred to.
    out["action_density"] = out["action_bdg2_density"]
    for k in range(4):
        out[f"N{k+1}"] = Nk[k]
    # interval dimension + nonlocal diagnostic
    Rf = R.astype(np.float32)
    R3 = np.rint((Rf @ Rf) @ Rf).astype(np.int64)
    f_int, n_int = _aggregate_interval_f(R, M, 16, R3)
    out["f_interval"] = f_int
    out["n_intervals_m16"] = n_int
    out["d_interval"] = mm_dimension(f_int) if np.isfinite(f_int) and 0 < f_int < 1 else np.nan
    f_long, n_long = _aggregate_interval_f(R, M, max(16, N // 8), R3)
    out["f_long"] = f_long
    out["n_intervals_long"] = n_long
    out["nonlocal_C"] = (f_long - f) if np.isfinite(f_long) else np.nan
    # height / rank width
    rank = height_ranks(R)
    h = int(rank.max()) if N else 0
    levels = np.bincount(rank)
    w = int(levels[1:].max()) if h else 0
    out["height"] = h
    out["width_rank"] = w
    out["height_width"] = h / w if w else np.nan
    # heterogeneity: rank-band ordering fractions
    if h > 0:
        band = np.minimum(3, 4 * (rank - 1) // h)
        obs = []
        for b in range(4):
            idx = np.where(band == b)[0]
            if len(idx) >= 16:
                sub = R[np.ix_(idx, idx)]
                obs.append(2.0 * sub.sum() / (len(idx) * (len(idx) - 1)))
        out["n_bands"] = len(obs)
        if len(obs) >= 2:
            obs = np.array(obs)
            out["heterogeneity"] = float(np.var(obs) / obs.mean() ** 2) if obs.mean() > 0 else 0.0
        else:
            out["heterogeneity"] = np.nan
    else:
        out["n_bands"] = 0
        out["heterogeneity"] = np.nan
    # degree heterogeneity (secondary)
    deg = (R.sum(axis=0) + R.sum(axis=1)) / max(N - 1, 1)
    out["degree_cv2"] = float(np.var(deg) / deg.mean() ** 2) if deg.mean() > 0 else 0.0
    return out


def action_bdg_from_counts(N, m_interior, dim=2):
    Nk = [int(np.sum(m_interior == k)) for k in range(4)]
    if dim == 2:
        S = N - 2 * Nk[0] + 4 * Nk[1] - 2 * Nk[2]
    elif dim == 4:
        S = N - Nk[0] + 9 * Nk[1] - 16 * Nk[2] + 8 * Nk[3]
    else:
        raise ValueError(f"dim must be 2 or 4, got {dim!r}")
    return float(S), Nk


def thin(R, rng, p=0.5):
    keep = rng.random(R.shape[0]) < p
    idx = np.where(keep)[0]
    return R[np.ix_(idx, idx)], idx


def rank_stratified_block(R, rng):
    """Experiment E blocking: order by (rank, random tiebreak), keep every 2nd."""
    rank = height_ranks(R)
    tie = rng.random(R.shape[0])
    order = np.lexsort((tie, rank))
    idx = np.sort(order[::2])
    return R[np.ix_(idx, idx)], idx
