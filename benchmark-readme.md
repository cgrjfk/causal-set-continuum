> **WITHDRAWN (2026-12-22 kernel correction):** this draft predates the
> corrected addable kernel; its dynamical/PT numbers are withdrawn.
> Use `paper-ijmpa-revised-v2/`, `fix-run/`, and `revised-run/` instead.

# Causal-set Appendix A benchmark (pilot)

Reproducible pilot run of Appendix A (Experiments A-E) of
*Target-Blind Continuum Emergence in Causal Set Quantum Gravity*.
Start with `report.md` (English summary) and `protocol.md` (all choices fixed
before the dynamical scan, including the BDG dimension/sign ambiguity resolution).

## Layout

- `protocol.md` — preregistered definitions, candidate rule, seeds, stopping
  rules, and the pre-scan addendum (proposal counts x5 after smoke tests).
- `report.md` — English report: methods, numbers, uncertainties, limitations.
- `code/causal.py` — observables, sprinklings, layered controls, thinning/blocking.
- `code/tests.py` — unit/sanity tests incl. brute-force detailed balance (N=4).
- `code/run_ab.py` — Experiments A/B. `code/mcmc.c` — C MCMC (natural labelings,
  closure-add/remove-cover moves; **withdrawn** — irreversible, detailed
  balance fails; see `fix-run/` for the corrected addable kernel).
  `code/run_c.py` — Experiment C scan
  + analysis cube (`--sensitivity4d` for the 4D-action check).
  `code/run_de.py` — Experiments D/E. `code/make_figures.py` — figures.
- `data/` — machine-readable outputs (below). `figures/` — PNG figures.

## Reproduce

```sh
cd ~/workspace/causal-set-benchmark
python3 code/tests.py                 # ~1 s, writes nothing (stdout)
python3 code/run_ab.py                # ~4 min wall (shared CPU)
python3 code/run_c.py                 # ~8 min wall; compiles code/mcmc.c with gcc -O3
python3 code/run_c.py --sensitivity4d # ~15 s
python3 code/run_de.py                # ~8 s (needs C outputs)
python3 code/make_figures.py
```

Dependencies: Python 3 with numpy/scipy/pandas/matplotlib; gcc. No numba.
Master seed 20261212; per-job/chain seeds derived deterministically and recorded
(`data/c_chain_configs.json`, `data/c_sens4d_chain_configs.json`, seed_index in
`data/ab_raw.csv`). Code file md5s at delivery:
causal.py d9d5c738bd16a8191daefc3c3feed91f; tests.py d726864229d359bf5d7e9dcd6c2fd094;
run_ab.py bb124a45faebcd7b766b5e25b08ed070; mcmc.c 4dd49787e35ba49ae82a063749158264;
run_c.py 765683208149e9fdb6c557c24daf4ae0; run_de.py 4ec4f290985a76c5eec7975500d935d7;
make_figures.py e298c7a60184e3aa433027ef58edf27f; protocol.md 7d539c59b7b78b3416f01280889d15a1.

## Data inventory (five required records + extras)

(i) A calibration: `data/ab_raw.csv` (per-realization, A+B),
`data/a_calibration_summary.csv`, `data/a_covariance_long.csv`,
`data/a_finite_size_drift.csv`.
(ii) B negative controls: same raw file + `data/b_layered_summary.csv`.
(iii) C observable-vs-beta cube: `data/c_cube_by_chain.csv`,
`data/c_cube_pooled.csv`, `data/c_action_histograms.csv`,
`data/c_snapshot_panel.csv`, raw series/snapshots in `data/c_series/`
(90 chains), configs `data/c_chain_configs.json`.
(iv) D RG displacement: `data/de_rg_raw.csv`, `data/de_rg_summary.csv`,
candidate record `data/de_candidate_record.json`.
(v) E cross-blocking: same D/E files (method column distinguishes maps).
Extras: 4D sensitivity `data/c_sens4d_*.csv`; test output `data/tests.txt`;
run logs `data/c_run.log`, `data/de_run.log`.

## Deviations from appendix/protocol defaults

- BDG dimension/sign not in paper: primary 2D BDG, weight exp(+beta S) (protocol §0).
- Proposals x5 vs protocol first version (pre-scan addendum, protocol §8);
  snapshots saved for all N (not only N>=192).
- No parallel tempering (preregistered pilot limitation; extreme-init hysteresis
  diagnostic instead). Beta>=0.2 chains are metastable/unequilibrated — see report.
- Balanced layered occupancy deterministic => zero observable variance in those rows.
