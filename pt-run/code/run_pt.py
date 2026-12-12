"""Parallel-tempering production runner.

Reuses the original benchmark definitions (protocol.md sec.1/4): naturally
labeled posets, 2D BDG S=N-2N1+4N2-2N3, weight exp(+beta S), add/remove-cover
moves with Hastings correction (code/pt.c, kernel identical to ../code/mcmc.c),
observable panel from causal.py (copied verbatim from ../code/causal.py).

Ladder design (from smoke tests, see pt-report.md): a coarse ladder
(Delta beta=0.025-0.05) gave near-zero swap acceptance at structural
transitions, so production uses a dense uniform ladder. Spacing grows with N
because per-proposal cost grows ~N^2; this tradeoff is reported, not hidden.

Usage: python3 code/run_pt.py [--smoke] [--ns 64,96,...]   (run from pt-run/)
Outputs: data/pt_configs.json, data/series/*.csv, data/swaps/*.csv,
         data/snapshots/*.snap, data/pt_run_log.json
"""
import argparse, json, os, subprocess, time
from multiprocessing import Pool
import numpy as np

MASTER_SEED = 20261213  # PT follow-up seed (original benchmark: 20261212)
SNAP_BETAS = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]
SWAP_EVERY = 2         # proposals per replica between exchange rounds (smoke: swap-every=1 gave empty-init traversals 30 vs 0 at 10)
RECORD_EVERY = 500     # matches original Experiment C record spacing
SNAPSHOT_EVERY = 20000

# N -> (beta spacing, proposals per replica)
DESIGN = {64: (0.01, 300000), 96: (0.01, 200000), 128: (0.01, 150000),
          192: (0.02, 80000), 256: (0.02, 60000)}


def betas_for(N):
    step, _ = DESIGN[N]
    n = int(round(0.8 / step))
    return [round(step * i, 6) for i in range(n + 1)]


def run_one(cfg):
    for d in ["data/series", "data/swaps", "data/snapshots"]:
        os.makedirs(d, exist_ok=True)
    tag = cfg["tag"]
    cmd = ["code/pt", "--n", str(cfg["N"]),
           "--betas", ",".join(str(b) for b in cfg["betas"]),
           "--seed", str(cfg["seed"]),
           "--proposals", str(cfg["proposals"]),
           "--burnin", str(cfg["burnin"]),
           "--swap-every", str(SWAP_EVERY),
           "--record-every", str(RECORD_EVERY),
           "--snapshot-every", str(SNAPSHOT_EVERY),
           "--snapshot-betas", ",".join(str(b) for b in SNAP_BETAS),
           "--init", cfg["init"],
           "--out", f"data/series/{tag}.csv",
           "--swaps", f"data/swaps/{tag}.csv",
           "--snapshots", f"data/snapshots/{tag}.snap"]
    t0 = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True)
    wall = time.time() - t0
    if r.returncode != 0:
        raise RuntimeError(f"{tag} failed: {r.stderr}")
    summary = {}
    for tok in r.stdout.split():
        if "=" in tok:
            k, v = tok.split("=", 1)
            summary[k] = int(v)
    return {**cfg, "wall_seconds": wall, "stderr": r.stderr.strip(), **summary}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--smoke", action="store_true",
                    help="N=64 only, 20000 proposals/replica, both inits")
    ap.add_argument("--ns", default="64,96,128,192,256")
    args = ap.parse_args()
    subprocess.run(["gcc", "-O3", "-march=native", "-o", "code/pt",
                    "code/pt.c", "-lm"], check=True)
    Ns = [64] if args.smoke else [int(x) for x in args.ns.split(",")]
    grid = [(N, init) for N in Ns for init in ["empty", "chain"]]
    seeds = np.random.SeedSequence(MASTER_SEED).spawn(len(grid))
    cfgs = []
    for i, (N, init) in enumerate(grid):
        proposals = 20000 if args.smoke else DESIGN[N][1]
        cfgs.append({"N": N, "init": init, "proposals": proposals,
                     "burnin": proposals // 4, "betas": betas_for(N),
                     "seed": int(seeds[i].generate_state(1, dtype=np.uint64)[0]),
                     "tag": f"pt_N{N}_{init}" + ("_smoke" if args.smoke else "")})
    meta = {"master_seed": MASTER_SEED, "snapshot_betas": SNAP_BETAS,
            "swap_every": SWAP_EVERY, "record_every": RECORD_EVERY,
            "snapshot_every": SNAPSHOT_EVERY,
            "design": {str(k): v for k, v in DESIGN.items()}, "configs": cfgs}
    with open("data/pt_configs.json", "w") as fh:
        json.dump(meta, fh, indent=1)
    t0 = time.time()
    with Pool(min(4, len(cfgs))) as pool:
        results = pool.map(run_one, cfgs)
    total_wall = time.time() - t0
    with open("data/pt_run_log.json", "w") as fh:
        json.dump({"total_wall_seconds": total_wall, "runs": results}, fh, indent=1)
    for r in results:
        print(f"{r['tag']}: wall={r['wall_seconds']:.1f}s "
              f"traversals={r.get('traversals')} round_trips={r.get('round_trips')}",
              flush=True)
    print(f"total wall {total_wall:.1f}s")


if __name__ == "__main__":
    main()
