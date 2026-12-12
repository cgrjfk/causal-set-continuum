"""Sanity/unit tests. Run: python3 code/tests.py  (exit nonzero on failure)."""
import itertools
import sys
import numpy as np
sys.path.insert(0, "code")
from causal import (mm_f, mm_dimension, sprinkling, layered, panel, action_bdg,
                    thin, interval_counts)

fails = []
def check(name, cond, extra=""):
    print(("PASS " if cond else "FAIL ") + name + (" " + str(extra) if extra else ""))
    if not cond:
        fails.append(name)

# MM values and inversion
check("f(2)=0.5", abs(mm_f(2) - 0.5) < 1e-12, mm_f(2))
check("f(4)=0.1", abs(mm_f(4) - 0.1) < 1e-12, mm_f(4))
for d in [1.5, 2, 3, 4, 6]:
    check(f"MM roundtrip d={d}", abs(mm_dimension(mm_f(d)) - d) < 1e-6)

rng = np.random.default_rng(7)
# Sprinkling transitivity + acyclicity
R, _ = sprinkling(3, 200, rng)
Rf = R.astype(int)
check("sprinkling transitive", bool(np.all((Rf @ Rf > 0) <= R | (np.eye(200, dtype=bool)))))
check("sprinkling acyclic", not np.any(R & R.T) and not np.any(np.diag(R)))

# Layered ordering fraction closed form (balanced)
for K in [4, 8, 16]:
    N = 256
    R, layer = layered(N, K, rng)
    sizes = np.bincount(layer, minlength=K)
    within = sum(s * (s - 1) // 2 for s in sizes)
    f_expected = 1 - within / (N * (N - 1) / 2)
    f = 2 * R.sum() / (N * (N - 1))
    check(f"layered K={K} f", abs(f - f_expected) < 1e-12, (f, f_expected))
    p = panel(R)
    check(f"layered K={K} height", p["height"] == K, p["height"])

# Action on chain / antichain / layered (hand computation)
for N in [10, 50]:
    chain = np.triu(np.ones((N, N), dtype=bool), 1)
    S, Nk = action_bdg(chain, 2)
    check(f"chain N={N} S2=N", S == N, (S, Nk))
    anti = np.zeros((N, N), dtype=bool)
    S, Nk = action_bdg(anti, 2)
    check(f"antichain N={N} S2=N", S == N, (S, Nk))
    S4, _ = action_bdg(chain, 4)
    # N - (N-1) + 9(N-2) - 16(N-3) + 8(N-4) = N-1 for N>=4
    check(f"chain N={N} S4", S4 == N - 1, S4)
# 2-layer, n per layer: links = n^2, no interior>=1 pairs across one gap
R, _ = layered(20, 2, rng)
S, Nk = action_bdg(R, 2)
check("2-layer S2 = N-2n^2", S == 20 - 2 * 100, (S, Nk))

# Interval counts brute force on random sprinkling
R, _ = sprinkling(2, 60, rng)
M, rel = interval_counts(R)
ok = True
for i, j in zip(*np.where(rel)):
    brute = int(np.sum(R[i] & R[:, j]))
    if brute != M[i, j]:
        ok = False
check("interval counts brute force", ok)

# Thinning induced order is a subposet (transitive, subset of relations)
R2, idx = thin(R, rng, 0.5)
check("thinning subposet", np.array_equal(R2, R[np.ix_(idx, idx)]))
Rf = R2.astype(int)
check("thinning transitive",
      bool(np.all((Rf @ Rf > 0) <= R2 | np.eye(len(idx), dtype=bool))))

# Relabeling invariance of panel
R, _ = sprinkling(4, 256, rng)
perm = rng.permutation(256)
p1, p2 = panel(R), panel(R[np.ix_(perm, perm)])
keys = ["ordering_fraction", "d_mm", "d_interval", "height", "width_rank",
        "heterogeneity", "nonlocal_C", "action_bdg2", "m1"]
def _eq(a, b):
    return (np.isnan(a) and np.isnan(b)) or abs(a - b) < 1e-9
check("panel relabeling invariant",
      all(_eq(p1[k], p2[k]) for k in keys),
      {k: (p1[k], p2[k]) for k in keys if abs(p1[k] - p2[k]) >= 1e-9})

# --- Brute-force detailed balance of MCMC kernel, all natural posets N=4 ---
def all_natural_posets(N):
    pairs = [(i, j) for i in range(N) for j in range(i + 1, N)]
    states = []
    for bits in itertools.product([0, 1], repeat=len(pairs)):
        R = np.zeros((N, N), dtype=bool)
        for b, (i, j) in zip(bits, pairs):
            R[i, j] = bool(b)
        # transitive?
        Rf = R.astype(int)
        if np.all((Rf @ Rf > 0) <= R):
            states.append(R)
    return states

def links_and_incomp(R):
    N = R.shape[0]
    M, rel = interval_counts(R)
    links = [(i, j) for i in range(N) for j in range(i + 1, N)
             if rel[i, j] and M[i, j] == 0]
    incomp = [(i, j) for i in range(N) for j in range(i + 1, N) if not rel[i, j]]
    return links, incomp

def transitions(R):
    """Yield (R_new, q_forward) for add/remove-cover kernel, type prob 1/2."""
    links, incomp = links_and_incomp(R)
    N = R.shape[0]
    if incomp:
        for (i, j) in incomp:
            Rn = R.copy()
            A = [a for a in range(N) if a == i or R[a, i]]
            B = [b for b in range(N) if b == j or R[j, b]]
            for a in A:
                for b in B:
                    Rn[a, b] = True
            yield Rn, 0.5 / len(incomp)
    if links:
        for (i, j) in links:
            Rn = R.copy()
            Rn[i, j] = False
            yield Rn, 0.5 / len(links)

states = all_natural_posets(4)
index = {R.tobytes(): k for k, R in enumerate(states)}
print(f"natural labeled posets N=4: {len(states)}")
for beta in [0.0, 0.4]:
    w = np.array([np.exp(beta * action_bdg(R, 2)[0]) for R in states])
    # transition matrix with Hastings acceptance as in protocol
    P = np.zeros((len(states), len(states)))
    for a, R in enumerate(states):
        Sa = action_bdg(R, 2)[0]
        row = 0.0
        for Rn, qf in transitions(R):
            b = index[Rn.tobytes()]
            # reverse proposal prob
            qr = sum(q for Rr, q in transitions(Rn) if np.array_equal(Rr, R))
            acc = min(1.0, np.exp(beta * (action_bdg(Rn, 2)[0] - Sa)) * qr / qf)
            P[a, b] += qf * acc
            row += qf * acc
        P[a, a] += 1.0 - row
    # detailed balance pi_a P_ab = pi_b P_ba, pi prop to w
    lhs = w[:, None] * P
    err = np.max(np.abs(lhs - lhs.T))
    check(f"detailed balance N=4 beta={beta}", err < 1e-10, f"max err {err:.2e}")
    check(f"transition rows sum to 1 beta={beta}",
          np.max(np.abs(P.sum(axis=1) - 1)) < 1e-12)
    # connectivity (ergodicity): P + I powers reach all
    reach = (P > 0) | np.eye(len(states), dtype=bool)
    for _ in range(6):
        reach = reach | (reach.astype(int) @ reach.astype(int) > 0)
    check(f"kernel connected N=4 beta={beta}", bool(np.all(reach)))

print("\n%d failures" % len(fails))
sys.exit(1 if fails else 0)
