"""Experiments A (sprinkling calibration) and B (layered negative controls)."""
import json
import sys
from multiprocessing import Pool
import numpy as np
import pandas as pd
sys.path.insert(0, "code")
from causal import sprinkling, layered, panel, MASTER_SEED

PANEL_KEYS = ["ordering_fraction", "d_mm", "d_interval", "f_interval", "m1", "m2",
              "mean_interval_frac", "link_fraction", "a0", "a1", "a2", "a3",
              "height", "width_rank", "height_width", "heterogeneity",
              "degree_cv2", "nonlocal_C", "action_bdg2_density",
              "action_bdg4_density"]


def jobs():
    """Fixed enumeration; seed per job derived from master SeedSequence spawn."""
    js = []
    for d in [2, 3, 4]:
        for N in [128, 256, 512, 1024]:
            for rep in range(20):
                js.append(("A", d, N, rep))
    for K in [4, 8, 16]:
        for N in [128, 256, 512, 1024]:
            for rep in range(20):
                js.append(("B", K, N, rep))
    for N in [128, 256, 512, 1024]:
        for rep in range(20):
            js.append(("B_unbal", 8, N, rep))
    return js


def run_one(args):
    idx, (exp, par, N, rep), seed = args
    rng = np.random.default_rng(seed)
    if exp == "A":
        R, _ = sprinkling(par, N, rng)
        row = {"experiment": "A", "d_true": par, "K": np.nan}
    elif exp == "B":
        R, _ = layered(N, par, rng, unbalanced=False)
        row = {"experiment": "B", "d_true": np.nan, "K": par}
    else:
        R, _ = layered(N, par, rng, unbalanced=True)
        row = {"experiment": "B_unbal", "d_true": np.nan, "K": par}
    row.update({"N": N, "rep": rep, "seed_index": idx})
    row.update(panel(R))
    return row


def summarize(df, group_cols, true_col=None):
    rows = []
    for keys, g in df.groupby(group_cols, dropna=False):
        if not isinstance(keys, tuple):
            keys = (keys,)
        base = dict(zip(group_cols, keys))
        base["n_rep"] = len(g)
        for k in PANEL_KEYS:
            v = g[k].astype(float)
            base[f"{k}_mean"] = v.mean()
            base[f"{k}_sd"] = v.std(ddof=1) if v.notna().sum() > 1 else np.nan
            base[f"{k}_sem"] = base[f"{k}_sd"] / np.sqrt(v.notna().sum()) if v.notna().sum() > 1 else np.nan
            base[f"{k}_nvalid"] = int(v.notna().sum())
        if true_col:
            base["d_mm_bias"] = base["d_mm_mean"] - base[true_col]
            base["d_interval_bias"] = base["d_interval_mean"] - base[true_col]
        rows.append(base)
    return pd.DataFrame(rows)


def main():
    js = jobs()
    seeds = np.random.SeedSequence(MASTER_SEED).spawn(len(js))
    args = [(i, js[i], seeds[i]) for i in range(len(js))]
    with Pool(4) as pool:
        rows = pool.map(run_one, args, chunksize=4)
    df = pd.DataFrame(rows)
    df.to_csv("data/ab_raw.csv", index=False)
    a = df[df.experiment == "A"]
    b = df[df.experiment != "A"]
    sa = summarize(a, ["d_true", "N"], true_col="d_true")
    sb = summarize(b, ["experiment", "K", "N"])
    sa.to_csv("data/a_calibration_summary.csv", index=False)
    sb.to_csv("data/b_layered_summary.csv", index=False)
    # covariance (long format) per (d,N) for A
    cov_rows = []
    for (d, N), g in a.groupby(["d_true", "N"]):
        C = g[PANEL_KEYS].astype(float).cov()
        for i, ki in enumerate(PANEL_KEYS):
            for j, kj in enumerate(PANEL_KEYS):
                cov_rows.append({"d_true": d, "N": N, "obs_i": ki, "obs_j": kj,
                                 "covariance": C.iloc[i, j]})
    pd.DataFrame(cov_rows).to_csv("data/a_covariance_long.csv", index=False)
    # finite-size drift for A
    drift = []
    for d, g in sa.groupby("d_true"):
        g = g.sort_values("N")
        for k in ["d_mm", "d_interval", "ordering_fraction", "nonlocal_C",
                  "heterogeneity", "height_width"]:
            slope = np.polyfit(np.log(g["N"]), g[f"{k}_mean"], 1)[0]
            drift.append({"d_true": d, "observable": k,
                          "mean_N128": g.iloc[0][f"{k}_mean"],
                          "mean_N1024": g.iloc[-1][f"{k}_mean"],
                          "drift_1024_minus_128": g.iloc[-1][f"{k}_mean"] - g.iloc[0][f"{k}_mean"],
                          "slope_vs_logN": slope})
    pd.DataFrame(drift).to_csv("data/a_finite_size_drift.csv", index=False)
    print(df.groupby("experiment").size())
    print(sa[["d_true", "N", "ordering_fraction_mean", "d_mm_mean", "d_mm_sd",
              "d_mm_bias", "d_interval_mean", "d_interval_bias",
              "nonlocal_C_mean", "height_mean", "width_rank_mean"]].to_string(index=False))
    print(sb[["experiment", "K", "N", "ordering_fraction_mean", "d_mm_mean",
              "height_mean", "width_rank_mean", "height_width_mean"]].to_string(index=False))


if __name__ == "__main__":
    main()
