"""WITHDRAWN: this script drives the original closure-add kernel
(code/mcmc.c), which is irreversible and does NOT satisfy detailed
balance.  Its dynamical results are withdrawn; do not use for
production and do not overwrite current artifacts with its output.
Refuses to run unless --allow-withdrawn-kernel is passed explicitly;
every artifact it then writes is labelled kernel=orig-withdrawn.
Corrected kernel: fix-run/code/fix.c --mode addable.

Experiment C: BDG dynamical scan via C MCMC + analysis cube.

Primary: 2D BDG, weight exp(+beta S). --sensitivity4d: 4D action, N=128,
empty init only, fewer proposals (labelled sensitivity check).
"""
import argparse
import json
import os
import subprocess
import sys
from multiprocessing import Pool
import numpy as np
import pandas as pd
sys.path.insert(0, "code")
from causal import panel, mm_dimension, MASTER_SEED

BETAS = [round(0.1 * i, 1) for i in range(9)]
KERNEL = "orig-withdrawn"


def atomic_write(path, write_fn):
    """Write via a temp file in the same directory, then rename."""
    tmp = f"{path}.tmp{os.getpid()}"
    try:
        write_fn(tmp)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def tau_ess(x):
    """Integrated autocorrelation time (Geyer initial positive sequence) + ESS."""
    x = np.asarray(x, dtype=float)
    n = len(x)
    if n < 10 or np.std(x) == 0:
        return np.nan, np.nan
    x = x - x.mean()
    # FFT autocorrelation
    f = np.fft.rfft(x, n=2 * n)
    acov = np.fft.irfft(f * np.conjugate(f))[:n] / n
    if acov[0] <= 0:
        return np.nan, np.nan
    rho = acov / acov[0]
    # Geyer: sum pairs Gamma_k = rho_{2k}+rho_{2k+1} while positive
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
    snaps = []
    if not os.path.exists(path):
        return snaps
    lines = open(path).read().splitlines()
    i = 0
    while i < len(lines):
        if lines[i].startswith("SNAP"):
            step = int(lines[i].split()[1])
            rows = lines[i + 1:i + 1 + N]
            R = np.zeros((N, N), dtype=bool)
            for r, line in enumerate(rows):
                for w in range(4):
                    word = int(line[w * 16:(w + 1) * 16], 16)
                    for b in range(64):
                        j = w * 64 + b
                        if j < N and (word >> b) & 1:
                            R[r, j] = True
            snaps.append((step, R))
            i += 1 + N
        else:
            i += 1
    return snaps


def run_chain(cfg):
    os.makedirs("data/c_series", exist_ok=True)
    tag = cfg["tag"]
    series = f"data/c_series/{tag}.csv"
    snap = f"data/c_series/{tag}.snap"
    cmd = ["code/mcmc", "--n", str(cfg["N"]), "--beta", str(cfg["beta"]),
           "--seed", str(cfg["seed"]), "--proposals", str(cfg["proposals"]),
           "--burnin", str(cfg["burnin"]), "--record-every", "500",
           "--snapshot-every", "20000", "--init", cfg["init"],
           "--action", str(cfg["action_dim"]),
           "--out", series, "--snapshots", snap]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"{tag} failed: {r.stderr}")
    return cfg


def analyze_chain(cfg):
    tag = cfg["tag"]
    df = pd.read_csv(f"data/c_series/{tag}.csv")
    post = df[df.proposal > cfg["burnin"]]
    row = {k: cfg[k] for k in ["N", "beta", "init", "action_dim", "proposals",
                               "burnin", "seed"]}
    row["tag"] = tag
    row["kernel"] = KERNEL
    # series action_density is S_dim/N for this chain's action_dim
    row["action_density_dim"] = cfg["action_dim"]
    for col in ["action_density", "ordering_fraction", "height", "n_links"]:
        v = post[col].astype(float)
        tau, ess = tau_ess(v.values)
        row[f"{col}_mean"] = v.mean()
        row[f"{col}_sd"] = v.std(ddof=1)
        row[f"{col}_tau_records"] = tau
        row[f"{col}_tau_proposals"] = tau * 500 if np.isfinite(tau) else np.nan
        row[f"{col}_ess"] = ess
        row[f"{col}_sem"] = v.std(ddof=1) / np.sqrt(ess) if np.isfinite(ess) and ess > 0 else np.nan
    last = df.iloc[-1]
    row["acceptance_rate"] = last.accepted_cum / cfg["proposals"]
    row["acceptance_add"] = last.accepted_add / max(last.proposed_add, 1)
    row["acceptance_remove"] = last.accepted_remove / max(last.proposed_remove, 1)
    # post-burn acceptance from cumulative counters at burnin boundary
    at_burn = df[df.proposal <= cfg["burnin"]].iloc[-1]
    row["acceptance_postburn"] = ((last.accepted_cum - at_burn.accepted_cum)
                                  / (cfg["proposals"] - cfg["burnin"]))
    row["d_mm_from_f_mean"] = mm_dimension(row["ordering_fraction_mean"])
    # snapshot panel
    snaps = parse_snapshots(f"data/c_series/{tag}.snap", cfg["N"])
    snap_rows = []
    for step, R in snaps[-8:]:
        p = panel(R)
        p.update({"tag": tag, "N": cfg["N"], "beta": cfg["beta"],
                  "init": cfg["init"], "action_dim": cfg["action_dim"],
                  "kernel": KERNEL, "snapshot_step": step})
        snap_rows.append(p)
    if snap_rows:
        sdf = pd.DataFrame(snap_rows)
        for k in ["d_mm", "d_interval", "ordering_fraction", "m1", "m2",
                  "height_width", "heterogeneity", "nonlocal_C", "link_fraction",
                  "action_bdg2_density", "action_bdg4_density"]:
            row[f"snap_{k}_mean"] = sdf[k].astype(float).mean()
            row[f"snap_{k}_sd"] = sdf[k].astype(float).std(ddof=1)
        row["n_snapshots"] = len(snap_rows)
    return row, snap_rows, post[["proposal", "action_density",
                                  "ordering_fraction"]].assign(tag=tag)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--sensitivity4d", action="store_true")
    ap.add_argument("--allow-withdrawn-kernel", action="store_true",
                    help="required: acknowledge this reruns the withdrawn "
                         "orig kernel and overwrites data/c_* artifacts "
                         "(labelled kernel=orig-withdrawn)")
    args = ap.parse_args()
    if not args.allow_withdrawn_kernel:
        ap.error("WITHDRAWN kernel: refusing to run/overwrite current "
                 "artifacts; pass --allow-withdrawn-kernel to reproduce "
                 "withdrawn results explicitly")
    print("WARNING: running WITHDRAWN orig kernel; outputs labelled "
          "kernel=orig-withdrawn", file=sys.stderr)
    subprocess.run(["gcc", "-O3", "-march=native", "-o", "code/mcmc",
                    "code/mcmc.c", "-lm"], check=True)
    cfgs = []
    if args.sensitivity4d:
        seeds = np.random.SeedSequence(MASTER_SEED + 777).spawn(len(BETAS))
        for i, beta in enumerate(BETAS):
            cfgs.append({"N": 128, "beta": beta, "init": "empty", "action_dim": 4,
                         "proposals": 100000, "burnin": 25000,
                         "seed": int(seeds[i].generate_state(1, dtype=np.uint64)[0]),
                         "tag": f"sens4d_N128_b{beta:.1f}_empty"})
        prefix = "c_sens4d"
    else:
        grid = [(N, beta, init) for N in [64, 96, 128, 192, 256]
                for beta in BETAS for init in ["empty", "chain"]]
        seeds = np.random.SeedSequence(MASTER_SEED + 1).spawn(len(grid))
        for i, (N, beta, init) in enumerate(grid):
            proposals = 300000 if N <= 128 else 200000
            cfgs.append({"N": N, "beta": beta, "init": init, "action_dim": 2,
                         "proposals": proposals, "burnin": proposals // 4,
                         "seed": int(seeds[i].generate_state(1, dtype=np.uint64)[0]),
                         "tag": f"N{N}_b{beta:.1f}_{init}"})
        prefix = "c"
    for cfg in cfgs:
        cfg["kernel"] = KERNEL
    def _write_configs(tmp):
        with open(tmp, "w") as fh:
            json.dump(cfgs, fh, indent=1)
    atomic_write(f"data/{prefix}_chain_configs.json", _write_configs)
    with Pool(4) as pool:
        pool.map(run_chain, cfgs)
    with Pool(4) as pool:
        results = pool.map(analyze_chain, cfgs)
    chain_df = pd.DataFrame([r[0] for r in results])
    atomic_write(f"data/{prefix}_cube_by_chain.csv",
                 lambda tmp: chain_df.to_csv(tmp, index=False))
    snap_df = pd.DataFrame([s for r in results for s in r[1]])
    atomic_write(f"data/{prefix}_snapshot_panel.csv",
                 lambda tmp: snap_df.to_csv(tmp, index=False))
    if args.sensitivity4d:
        cols = ["N", "beta", "kernel", "action_density_dim",
                "action_density_mean", "snap_action_bdg2_density_mean",
                "snap_action_bdg4_density_mean", "ordering_fraction_mean",
                "snap_d_mm_mean", "acceptance_postburn"]
        print(chain_df[[c for c in cols if c in chain_df]]
              .to_string(index=False))
        return
    # pooled per (N,beta) diagnostics
    rows, hist_rows = [], []
    post_all = pd.concat([r[2] for r in results])
    cfg_by_tag = {c["tag"]: c for c in cfgs}
    post_all["N"] = post_all.tag.map(lambda t: cfg_by_tag[t]["N"])
    post_all["beta"] = post_all.tag.map(lambda t: cfg_by_tag[t]["beta"])
    post_all["init"] = post_all.tag.map(lambda t: cfg_by_tag[t]["init"])
    for (N, beta), g in chain_df.groupby(["N", "beta"]):
        e = g[g.init == "empty"].iloc[0]
        c = g[g.init == "chain"].iloc[0]
        row = {"N": N, "beta": beta, "kernel": KERNEL,
               "action_density_dim": 2}
        for col in ["action_density", "ordering_fraction"]:
            row[f"{col}_mean_pooled"] = np.mean([e[f"{col}_mean"], c[f"{col}_mean"]])
            diff = e[f"{col}_mean"] - c[f"{col}_mean"]
            se = np.sqrt(e[f"{col}_sem"] ** 2 + c[f"{col}_sem"] ** 2)
            row[f"{col}_seed_diff_empty_minus_chain"] = diff
            row[f"{col}_seed_z"] = diff / se if se > 0 else np.nan
        for col in ["snap_d_mm_mean", "snap_d_interval_mean", "snap_m1_mean",
                    "snap_height_width_mean", "snap_heterogeneity_mean",
                    "snap_nonlocal_C_mean", "height_mean", "acceptance_postburn",
                    "action_density_ess", "ordering_fraction_ess",
                    "action_density_tau_proposals"]:
            row[col] = np.mean([e[col], c[col]])
        # bimodality of pooled post-burn action density
        v = post_all[(post_all.N == N) & (post_all.beta == beta)]["action_density"].values
        from scipy import stats
        sk, ku = stats.skew(v), stats.kurtosis(v, fisher=False)
        row["action_density_skew"] = sk
        row["action_density_kurtosis"] = ku
        row["bimodality_coefficient"] = (sk ** 2 + 1) / ku if ku > 0 else np.nan
        counts, edges = np.histogram(v, bins=20)
        for i in range(20):
            hist_rows.append({"N": N, "beta": beta, "kernel": KERNEL,
                              "bin_lo": edges[i],
                              "bin_hi": edges[i + 1], "count": counts[i]})
        rows.append(row)
    pooled = pd.DataFrame(rows)
    atomic_write("data/c_cube_pooled.csv",
                 lambda tmp: pooled.to_csv(tmp, index=False))
    atomic_write("data/c_action_histograms.csv",
                 lambda tmp: pd.DataFrame(hist_rows).to_csv(tmp, index=False))
    pd.set_option("display.width", 250)
    print(pooled[["N", "beta", "action_density_mean_pooled",
                  "ordering_fraction_mean_pooled", "snap_d_mm_mean",
                  "ordering_fraction_seed_diff_empty_minus_chain",
                  "ordering_fraction_seed_z", "bimodality_coefficient",
                  "acceptance_postburn", "action_density_ess"]].to_string(index=False))


if __name__ == "__main__":
    main()
