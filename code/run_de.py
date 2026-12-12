"""Experiments D (random thinning RG) and E (rank-stratified blocking)."""
import json
import sys
from multiprocessing import Pool
import numpy as np
import pandas as pd
sys.path.insert(0, "code")
from causal import panel, thin, rank_stratified_block, MASTER_SEED
from run_c import parse_snapshots

OBS = ["ordering_fraction", "d_mm", "d_interval", "m1", "m2", "height_width",
       "heterogeneity", "nonlocal_C", "link_fraction", "action_density"]


def candidate_betas():
    """Preregistered retention rule (protocol section 5), N=256."""
    pooled = pd.read_csv("data/c_cube_pooled.csv")
    chain = pd.read_csv("data/c_cube_by_chain.csv")
    retained, reasons = [], {}
    for beta, g in pooled[pooled.N == 256].groupby("beta"):
        ch = chain[(chain.N == 256) & (chain.beta == beta)]
        checks = {
            "d_mm_in_[1.5,6]": bool(((ch.snap_d_mm_mean >= 1.5) &
                                     (ch.snap_d_mm_mean <= 6)).all()),
            "f_in_[0.02,0.6]": bool(((ch.ordering_fraction_mean >= 0.02) &
                                     (ch.ordering_fraction_mean <= 0.6)).all()),
            "seed_|z|<3": bool(abs(g.ordering_fraction_seed_z.iloc[0]) < 3),
            "acceptance>0.01": bool((ch.acceptance_postburn > 0.01).all()),
            "ESS_action>50": bool((ch.action_density_ess > 50).all()),
        }
        reasons[str(beta)] = checks
        if all(checks.values()):
            retained.append(float(beta))
    return retained, reasons


def process_snapshot(args):
    beta, init, step, R, seed = args
    rng = np.random.default_rng(seed)
    before = panel(R)
    rows = []
    for method, fn in [("D_thinning_p0.5", lambda r: thin(R, r, 0.5)[0]),
                       ("E_rank_stratified", lambda r: rank_stratified_block(R, r)[0])]:
        for rep in range(4):
            after = panel(fn(rng))
            row = {"beta": beta, "init": init, "snapshot_step": step,
                   "method": method, "rep": rep, "N_before": R.shape[0],
                   "N_after": after["N"]}
            for k in OBS:
                row[f"before_{k}"] = before[k]
                row[f"after_{k}"] = after[k]
                row[f"delta_{k}"] = after[k] - before[k]
            rows.append(row)
    return rows


def main():
    retained, reasons = candidate_betas()
    diagnostic = len(retained) == 0
    betas = retained if retained else [0.0, 0.2, 0.4, 0.6, 0.8]
    print("retained candidates:", retained, "diagnostic mode:", diagnostic)
    print(json.dumps(reasons, indent=1))
    jobs = []
    for beta in betas:
        for init in ["empty", "chain"]:
            tag = f"N256_b{beta:.1f}_{init}"
            snaps = parse_snapshots(f"data/c_series/{tag}.snap", 256)[-8:]
            for step, R in snaps:
                jobs.append((beta, init, step, R))
    seeds = np.random.SeedSequence(MASTER_SEED + 2).spawn(len(jobs))
    args = [(b, i, s, R, seeds[k]) for k, (b, i, s, R) in enumerate(jobs)]
    with Pool(4) as pool:
        results = pool.map(process_snapshot, args)
    raw = pd.DataFrame([r for rows in results for r in rows])
    raw["candidate_retained"] = not diagnostic
    raw.to_csv("data/de_rg_raw.csv", index=False)
    # beta_eff projection: closest scan f at N=128
    pooled = pd.read_csv("data/c_cube_pooled.csv")
    scan128 = pooled[pooled.N == 128].sort_values("beta")
    f_scan = scan128.ordering_fraction_mean_pooled.values
    beta_grid = scan128.beta.values
    monotonic = bool(np.all(np.diff(f_scan) >= 0) or np.all(np.diff(f_scan) <= 0))
    rows = []
    for (beta, method), g in raw.groupby(["beta", "method"]):
        row = {"beta": beta, "method": method, "n_replicates": len(g),
               "candidate_retained": not diagnostic,
               "N_after_mean": g.N_after.mean()}
        norm_terms = []
        for k in OBS:
            d = g[f"delta_{k}"].astype(float)
            row[f"before_{k}"] = g[f"before_{k}"].astype(float).mean()
            row[f"after_{k}"] = g[f"after_{k}"].astype(float).mean()
            row[f"delta_{k}"] = d.mean()
            row[f"delta_{k}_se"] = d.std(ddof=1) / np.sqrt(d.notna().sum())
        for k in ["ordering_fraction", "d_mm", "m1", "height_width", "heterogeneity"]:
            sd = g[f"before_{k}"].astype(float).std(ddof=1)
            norm_terms.append((row[f"delta_{k}"] / (sd + 1e-12)) ** 2
                              if np.isfinite(row[f"delta_{k}"]) else np.nan)
        row["normalized_displacement"] = float(np.sqrt(np.nansum(norm_terms)))
        f_after = row["after_ordering_fraction"]
        j = int(np.argmin(np.abs(f_scan - f_after)))
        row["beta_eff_closest_f"] = float(beta_grid[j])
        row["delta_beta_eff"] = float(beta_grid[j] - beta)
        row["projection_scan_monotonic"] = monotonic
        rows.append(row)
    summ = pd.DataFrame(rows)
    summ.to_csv("data/de_rg_summary.csv", index=False)
    with open("data/de_candidate_record.json", "w") as fh:
        json.dump({"retained_betas": retained, "diagnostic_mode": diagnostic,
                   "betas_used": betas, "checks_by_beta": reasons,
                   "scan_f_N128": dict(zip(map(str, beta_grid), map(float, f_scan))),
                   "scan_f_monotonic": monotonic}, fh, indent=1)
    pd.set_option("display.width", 250)
    print(summ[["beta", "method", "before_ordering_fraction",
                "after_ordering_fraction", "delta_ordering_fraction",
                "before_d_mm", "after_d_mm", "delta_d_mm",
                "normalized_displacement", "beta_eff_closest_f"]].to_string(index=False))


if __name__ == "__main__":
    main()
