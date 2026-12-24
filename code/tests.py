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
        "heterogeneity", "nonlocal_C", "action_bdg2", "action_bdg2_density",
        "action_bdg4", "action_bdg4_density", "m1"]
def _eq(a, b):
    return (np.isnan(a) and np.isnan(b)) or abs(a - b) < 1e-9
check("panel relabeling invariant",
      all(_eq(p1[k], p2[k]) for k in keys),
      {k: (p1[k], p2[k]) for k in keys if abs(p1[k] - p2[k]) >= 1e-9})

# --- Brute-force detailed balance, all natural posets N=4 ---
# Three kernels, each mirroring the *production* acceptance formula of the
# C code it names (not an idealized Hastings ratio):
#   orig    = code/mcmc.c (WITHDRAWN closure-add kernel): add closure of a
#             uniform incomparable pair, log_acc = beta*dS + log(n_incomp)
#             - log(n_links'); remove a uniform cover, log_acc = beta*dS
#             + log(n_links) - log(n_incomp').  This does NOT satisfy
#             detailed balance; it is the negative control below and must
#             show a clearly nonzero DB residual.  (An earlier version of
#             this test silently used exact reverse-proposal ratios, which
#             turns orig into the reject variant and falsely passed.)
#   reject  = fix-run/code/fix.c --mode reject: same proposals/formulas as
#             orig, but closure adds creating >=2 relations are rejected.
#   addable = fix-run/code/fix.c --mode addable (corrected production
#             kernel): add a uniform addable pair (single relation),
#             log_acc = beta*dS + log(n_addable) - log(n_links'); remove
#             log_acc = beta*dS + log(n_links) - log(n_addable').
def all_natural_posets(N):
    pairs = [(i, j) for i in range(N) for j in range(i + 1, N)]
    states = []
    for bits in itertools.product([0, 1], repeat=len(pairs)):
        R = np.zeros((N, N), dtype=bool)
        for b, (i, j) in zip(bits, pairs):
            R[i, j] = bool(b)
        Rf = R.astype(int)
        if np.all((Rf @ Rf > 0) <= R):
            states.append(R)
    return states

def pair_lists(R):
    """(links, incomparable, addable) pair lists, as in fix.c compute()."""
    N = R.shape[0]
    M, rel = interval_counts(R)
    links, incomp, addable = [], [], []
    for i in range(N):
        for j in range(i + 1, N):
            if rel[i, j]:
                if M[i, j] == 0:
                    links.append((i, j))
            else:
                incomp.append((i, j))
                # past(i) subset past(j) and future(j) subset future(i)
                if not np.any(R[:, i] & ~R[:, j]) and \
                        not np.any(R[j, :] & ~R[i, :]):
                    addable.append((i, j))
    return links, incomp, addable

def closure_add(R, i, j):
    N = R.shape[0]
    Rn = R.copy()
    A = [a for a in range(N) if a == i or R[a, i]]
    B = [b for b in range(N) if b == j or R[j, b]]
    for a in A:
        for b in B:
            Rn[a, b] = True
    return Rn

def transition_matrix(states, index, mode, beta):
    """P for one kernel, acceptance exactly as in the named C code."""
    if mode not in ("orig", "reject", "addable"):
        raise ValueError(mode)
    P = np.zeros((len(states), len(states)))
    for a, R in enumerate(states):
        Sa = action_bdg(R, 2)[0]
        links, incomp, addable = pair_lists(R)
        row = 0.0
        # add half (move type prob 1/2; empty list = stay)
        props = addable if mode == "addable" else incomp
        for (i, j) in props:
            Rn = closure_add(R, i, j)
            if mode == "reject" and int(Rn.sum()) - int(R.sum()) > 1:
                continue  # rejected outright: mass stays on diagonal
            clinks, cincomp, caddable = pair_lists(Rn)
            log_acc = (beta * (action_bdg(Rn, 2)[0] - Sa)
                       + np.log(len(props)) - np.log(len(clinks)))
            acc = min(1.0, np.exp(log_acc))
            P[a, index[Rn.tobytes()]] += 0.5 / len(props) * acc
            row += 0.5 / len(props) * acc
        # remove half
        for (i, j) in links:
            Rn = R.copy()
            Rn[i, j] = False
            clinks, cincomp, caddable = pair_lists(Rn)
            rev = len(caddable) if mode == "addable" else len(cincomp)
            log_acc = (beta * (action_bdg(Rn, 2)[0] - Sa)
                       + np.log(len(links)) - np.log(rev))
            acc = min(1.0, np.exp(log_acc))
            P[a, index[Rn.tobytes()]] += 0.5 / len(links) * acc
            row += 0.5 / len(links) * acc
        P[a, a] += 1.0 - row
    return P

states = all_natural_posets(4)
index = {R.tobytes(): k for k, R in enumerate(states)}
print(f"natural labeled posets N=4: {len(states)}")
for beta in [0.0, 0.4]:
    w = np.array([np.exp(beta * action_bdg(R, 2)[0]) for R in states])
    for mode in ["orig", "reject", "addable"]:
        P = transition_matrix(states, index, mode, beta)
        lhs = w[:, None] * P
        err = np.max(np.abs(lhs - lhs.T)) / w.sum()  # pi-normalized residual
        check(f"transition rows sum to 1 {mode} beta={beta}",
              np.max(np.abs(P.sum(axis=1) - 1)) < 1e-12)
        if mode == "orig":
            # Negative control: withdrawn kernel must FAIL detailed balance
            # by a wide margin; a pass here means the test is not testing
            # the production orig formula.
            check(f"detailed balance FAILS for withdrawn orig beta={beta} "
                  f"(negative control)", err > 1e-3,
                  f"max pi-normalized DB residual {err:.3e}")
            asym = int(np.sum((P > 0) & (P.T == 0)
                              & ~np.eye(len(states), dtype=bool)))
            check(f"orig support asymmetric beta={beta}", asym > 0,
                  f"{asym} directed edges without reverse")
        else:
            check(f"detailed balance {mode} beta={beta}", err < 1e-10,
                  f"max pi-normalized DB residual {err:.2e}")
            reach = (P > 0) | np.eye(len(states), dtype=bool)
            for _ in range(6):
                reach = reach | (reach.astype(int) @ reach.astype(int) > 0)
            check(f"kernel connected {mode} beta={beta}",
                  bool(np.all(reach)))

print("\n%d failures" % len(fails))
sys.exit(1 if fails else 0)
