"""Analysis for PT production runs: per-(N,beta,init) summaries with ESS,
two-initialization agreement, snapshot observable panel, swap rates,
comparison vs original Experiment C, figures.

Run from pt-run/:  python3 code/analyze_pt.py
Inputs: data/pt_configs.json, data/pt_run_log.json, data/series/, data/swaps/,
        data/snapshots/, ../data/c_cube_by_chain.csv (original, read-only)
Outputs: data/pt_summary_by_init.csv, data/pt_agreement.csv,
         data/pt_snapshot_panel.csv, data/pt_swap_summary.csv,
         data/pt_vs_original.csv, figures/figPT_beta_scan.png,
         figures/figPT_swap_rates.png, figures/figPT_agreement.png
"""
import json, os, sys
import numpy as np
import pandas as pd
sys.path.insert(0, "code")
from causal import panel, mm_dimension

RECORD_EVERY = 500


def tau_ess(x):
    """Geyer initial-positive-sequence tau_int + ESS (same as original run_c)."""
    x = np.asarray(x, dtype=float)
    n = len(x)
    if n < 10 or np.std(x) == 0:
        return np.nan, np.nan
    x = x - x.mean()
    f = np.fft.rfft(x, n=2 * n)
    acov = np.fft.irfft(f * np.conjugate(f))[:n] / n
    if acov[0] <= 0:
        return np.nan, np.nan
    rho = acov / acov[0]
    tau = -0.5
    k = 0
    while 2 * k + 1 < n:
        pair = rho[2 * k] + rho[2 * k + 1]
        if pair <= 0:
            break
        tau += pair
        k += 1
    tau = max(tau, 0.5)
    return float(tau), float(n / (2 * tau))


def parse_snapshots(path, N):
    """Snapshot blocks: 'SNAP <proposal> <beta>' then N hex lines."""
    snaps = []
    if not os.path.exists(path):
        return snaps
    lines = open(path).read().splitlines()
    i = 0
    while i < len(lines):
        if lines[i].startswith("SNAP"):
            parts = lines[i].split()
            step, beta = int(parts[1]), float(parts[2])
            rows = lines[i + 1:i + 1 + N]
            R = np.zeros((N, N), dtype=bool)
            for r, line in enumerate(rows):
                for w in range(4):
                    word = int(line[w * 16:(w + 1) * 16], 16)
                    for b in range(64):
                        j = w * 64 + b
                        if j < N and (word >> b) & 1:
                            R[r, j] = True
            snaps.append((step, beta, R))
            i += 1 + N
        else:
            i += 1
    return snaps


def main():
    meta = json.load(open("data/pt_configs.json"))
    cfgs = meta["configs"]
    rows, snap_rows, swap_rows = [], [], []
    for cfg in cfgs:
        tag, N, init = cfg["tag"], cfg["N"], cfg["init"]
        df = pd.read_csv(f"data/series/{tag}.csv")
        post = df[df.proposal > cfg["burnin"]]
        for beta, g in post.groupby("beta"):
            g = g.sort_values("proposal")
            row = {"N": N, "beta": round(beta, 6), "init": init, "tag": tag,
                   "proposals": cfg["proposals"], "burnin": cfg["burnin"],
                   "n_records": len(g)}
            for col in ["action_density", "ordering_fraction", "height"]:
                v = g[col].astype(float).values
                tau, ess = tau_ess(v)
                row[f"{col}_mean"] = v.mean()
                row[f"{col}_sd"] = v.std(ddof=1)
                row[f"{col}_tau_proposals"] = tau * RECORD_EVERY if np.isfinite(tau) else np.nan
                row[f"{col}_ess"] = ess
                row[f"{col}_sem"] = v.std(ddof=1) / np.sqrt(ess) if np.isfinite(ess) and ess > 0 else np.nan
            row["d_mm_from_f_mean"] = mm_dimension(row["ordering_fraction_mean"])
            # bimodality of action density within this init (not pooled across inits)
            from scipy import stats
            v = g["action_density"].values
            sk, ku = stats.skew(v), stats.kurtosis(v, fisher=False)
            row["action_density_skew"] = sk
            row["bimodality_coefficient"] = (sk ** 2 + 1) / ku if ku > 0 else np.nan
            rows.append(row)
        sw = pd.read_csv(f"data/swaps/{tag}.csv")
        sw["N"], sw["init"], sw["tag"] = N, init, tag
        swap_rows.append(sw)
        snaps = parse_snapshots(f"data/snapshots/{tag}.snap", N)
        # keep at most last 12 snapshots per beta for panel (cost control)
        by_beta = {}
        for step, beta, R in snaps:
            by_beta.setdefault(round(beta, 6), []).append((step, R))
        for beta, lst in by_beta.items():
            for step, R in lst[-12:]:
                p = panel(R)
                p.update({"tag": tag, "N": N, "beta": beta, "init": init,
                          "snapshot_step": step})
                snap_rows.append(p)
    summ = pd.DataFrame(rows)
    summ.to_csv("data/pt_summary_by_init.csv", index=False)
    snap_df = pd.DataFrame(snap_rows)
    snap_df.to_csv("data/pt_snapshot_panel.csv", index=False)
    swaps = pd.concat(swap_rows)
    swaps.to_csv("data/pt_swap_summary.csv", index=False)

    # snapshot panel means merged into summary
    if len(snap_df):
        agg = snap_df.groupby(["N", "beta", "init"]).agg(
            snap_d_mm_mean=("d_mm", "mean"), snap_d_interval_mean=("d_interval", "mean"),
            snap_height_mean=("height", "mean"), snap_width_mean=("width_rank", "mean"),
            snap_height_width_mean=("height_width", "mean"),
            snap_heterogeneity_mean=("heterogeneity", "mean"),
            snap_nonlocal_C_mean=("nonlocal_C", "mean"),
            snap_m1_mean=("m1", "mean"), snap_link_fraction_mean=("link_fraction", "mean"),
            n_snapshots=("d_mm", "size")).reset_index()
        summ = summ.merge(agg, on=["N", "beta", "init"], how="left")
        summ.to_csv("data/pt_summary_by_init.csv", index=False)

    # two-initialization agreement per (N,beta)
    agree = []
    for (N, beta), g in summ.groupby(["N", "beta"]):
        e = g[g.init == "empty"]
        c = g[g.init == "chain"]
        if not len(e) or not len(c):
            continue
        e, c = e.iloc[0], c.iloc[0]
        row = {"N": N, "beta": beta}
        for col in ["action_density", "ordering_fraction", "height"]:
            diff = e[f"{col}_mean"] - c[f"{col}_mean"]
            se = np.sqrt(e[f"{col}_sem"] ** 2 + c[f"{col}_sem"] ** 2)
            row[f"{col}_empty"] = e[f"{col}_mean"]
            row[f"{col}_chain"] = c[f"{col}_mean"]
            row[f"{col}_diff_empty_minus_chain"] = diff
            row[f"{col}_z"] = diff / se if se > 0 else np.nan
            row[f"{col}_ess_min"] = min(e[f"{col}_ess"], c[f"{col}_ess"])
        row["d_mm_empty"] = e["d_mm_from_f_mean"]
        row["d_mm_chain"] = c["d_mm_from_f_mean"]
        agree.append(row)
    agree = pd.DataFrame(agree)
    agree.to_csv("data/pt_agreement.csv", index=False)

    # comparison vs original Experiment C at beta in {0,0.1,...,0.8}
    orig_path = "../data/c_cube_by_chain.csv"
    if os.path.exists(orig_path):
        orig = pd.read_csv(orig_path)
        orig = orig[orig.action_dim == 2]
        comp = []
        for _, r in summ.iterrows():
            if abs(r.beta * 10 - round(r.beta * 10)) > 1e-9:
                continue
            o = orig[(orig.N == r.N) & (np.isclose(orig.beta, r.beta)) &
                     (orig.init == r.init)]
            if not len(o):
                continue
            o = o.iloc[0]
            comp.append({"N": r.N, "beta": r.beta, "init": r.init,
                         "pt_action_density": r.action_density_mean,
                         "orig_action_density": o.action_density_mean,
                         "pt_f": r.ordering_fraction_mean,
                         "orig_f": o.ordering_fraction_mean,
                         "pt_height": r.height_mean, "orig_height": o.height_mean,
                         "pt_ess_action": r.action_density_ess,
                         "orig_ess_action": o.action_density_ess})
        pd.DataFrame(comp).to_csv("data/pt_vs_original.csv", index=False)


    # Branch thermodynamic integration: d logZ/dbeta = <S>_beta.
    # Each initialization follows a (possibly metastable) branch; branches
    # agree at beta<=0.1, so Delta logZ_empty-chain(beta) =
    # int_0^beta (<S>_empty - <S>_chain) dbeta estimates the log weight
    # ratio of the two branches (positive => empty/crystallized branch
    # dominates equilibrium). Caveat: branch-internal equilibration assumed.
    ti_rows = []
    for N, g in summ.groupby("N"):
        e = g[g.init == "empty"].sort_values("beta")
        c = g[g.init == "chain"].sort_values("beta")
        m = e.merge(c, on="beta", suffixes=("_e", "_c"))
        dS = (m.action_density_mean_e - m.action_density_mean_c).values * N
        b = m.beta.values
        integ = np.concatenate([[0], np.cumsum(0.5 * (dS[1:] + dS[:-1]) * np.diff(b))])
        for bi, di, ii in zip(b, dS, integ):
            ti_rows.append({"N": N, "beta": bi, "delta_S_empty_minus_chain": di,
                            "delta_logZ_empty_minus_chain": ii,
                            "delta_logZ_per_N": ii / N})
    pd.DataFrame(ti_rows).to_csv("data/pt_branch_TI.csv", index=False)

    make_figures(summ, agree, swaps)
    pd.set_option("display.width", 250)
    print(agree.round(4).to_string(index=False))


def make_figures(summ, agree, swaps):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    os.makedirs("figures", exist_ok=True)
    Ns = sorted(summ.N.unique())
    # Fig 1: beta scan, two inits, f / action density / d_mm
    fig, axes = plt.subplots(3, len(Ns), figsize=(3.2 * len(Ns), 8),
                             sharex=True, squeeze=False)
    for j, N in enumerate(Ns):
        for i, (col, lab) in enumerate([("ordering_fraction_mean", "f"),
                                        ("action_density_mean", "S/N"),
                                        ("d_mm_from_f_mean", "d_MM (from mean f)")]):
            ax = axes[i][j]
            for init, mk in [("empty", "o-"), ("chain", "s--")]:
                g = summ[(summ.N == N) & (summ.init == init)].sort_values("beta")
                ax.plot(g.beta, g[col], mk, ms=3, label=init)
            ax.set_title(f"N={N}" if i == 0 else "")
            if j == 0:
                ax.set_ylabel(lab)
            if i == 2:
                ax.set_xlabel("beta")
            ax.grid(alpha=0.3)
        axes[0][j].legend(fontsize=8)
    fig.suptitle("Parallel tempering beta scan: empty vs chain initialization")
    fig.tight_layout()
    fig.savefig("figures/figPT_beta_scan.png", dpi=150)
    plt.close(fig)
    # Fig 2: swap rates
    fig, axes = plt.subplots(1, len(Ns), figsize=(3.2 * len(Ns), 3.2),
                             sharey=True, squeeze=False)
    for j, N in enumerate(Ns):
        ax = axes[0][j]
        for init, mk in [("empty", "o-"), ("chain", "s--")]:
            g = swaps[(swaps.N == N) & (swaps.init == init)].sort_values("beta_lo")
            ax.plot(0.5 * (g.beta_lo + g.beta_hi), g.rate_postburn, mk, ms=3, label=init)
        ax.axhspan(0.2, 0.5, color="green", alpha=0.12)
        ax.set_title(f"N={N}"); ax.set_xlabel("beta (pair midpoint)")
        ax.set_ylim(-0.03, 1.03); ax.grid(alpha=0.3); ax.legend(fontsize=8)
    axes[0][0].set_ylabel("swap acceptance (post-burn)")
    fig.suptitle("Replica-exchange acceptance rates")
    fig.tight_layout()
    fig.savefig("figures/figPT_swap_rates.png", dpi=150)
    plt.close(fig)
    # Fig 3: agreement |Delta f| vs beta
    fig, ax = plt.subplots(figsize=(7, 4))
    for N in Ns:
        g = agree[agree.N == N].sort_values("beta")
        ax.plot(g.beta, g.ordering_fraction_diff_empty_minus_chain.abs(),
                "o-", ms=3, label=f"N={N}")
    ax.set_xlabel("beta"); ax.set_ylabel("|f_empty - f_chain| (PT)")
    ax.set_yscale("log"); ax.grid(alpha=0.3, which="both"); ax.legend()
    ax.set_title("Two-initialization disagreement under PT")
    fig.tight_layout()
    fig.savefig("figures/figPT_agreement.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    main()
