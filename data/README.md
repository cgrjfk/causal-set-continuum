# Data dictionary

> ## ⚠️ Withdrawn data in this directory
>
> Everything here from the dynamical scan (Experiment C, the 4D-action
> sensitivity check, and Experiments D/E) was produced with the
> original closure-add/remove-cover MCMC kernel, which is
> irreversible and does not satisfy detailed balance (found
> 2026-12-22). **All of those dynamical numbers are withdrawn in
> full** and must not be cited or reused as results. They are kept
> only as provenance/reproduction record for the withdrawn claims.
> The corrected-kernel data backing the current manuscript are in
> `../revised-run/data/` and `../fix-run/data/`, not here.
>
> Kernel-independent material here (Experiment A sprinkling
> calibration, Experiment B layered negative controls, unit tests)
> remains valid.

## Classification

| Files | Experiment | Kernel | Status |
|---|---|---|---|
| `ab_raw.csv`, `a_calibration_summary.csv`, `a_covariance_long.csv`, `a_finite_size_drift.csv` | A: sprinkling calibration | none (direct sampling) | **valid** |
| `b_layered_summary.csv` (rows also in `ab_raw.csv`) | B: layered negative controls | none (constructed ensembles) | **valid** |
| `tests.txt` | historical unit-test output for `code/causal.py` | n/a | **mostly valid, partly superseded**: the observable/sprinkling checks stand, but its `PASS detailed balance N=4` lines predate the kernel correction and are **withdrawn** — current `code/tests.py` treats the original kernel as a negative control that must *fail* detailed balance (see `../fix-run/fix-report.md`) |
| `c_cube_by_chain.csv`, `c_cube_pooled.csv`, `c_action_histograms.csv`, `c_snapshot_panel.csv`, `c_chain_configs.json`, `c_run.log`, `c_series/*` | C: BDG2 β-scan, N=64..256 | original closure-add (irreversible) | **WITHDRAWN** |
| `c_sens4d_cube_by_chain.csv`, `c_sens4d_snapshot_panel.csv`, `c_sens4d_chain_configs.json`, `c_series/sens4d_*` | C sensitivity: BDG4 action, N=128 | original closure-add | **WITHDRAWN** |
| `de_rg_raw.csv`, `de_rg_summary.csv`, `de_candidate_record.json`, `de_run.log` | D/E: coarse-graining / RG displacement | built on Experiment C snapshots | **WITHDRAWN** |

Experiment definitions are preregistered in `../protocol.md`
(historical record; its kernel claim is withdrawn, see the banner
there).

## Generating scripts and seeds

- A/B: `../code/run_ab.py` (observables in `../code/causal.py`).
  Master seed `20261212` (`MASTER_SEED` in `code/causal.py`);
  per-job seeds are `numpy.random.SeedSequence(20261212).spawn(...)`
  in fixed job enumeration order; `ab_raw.csv` records `seed_index`
  per row.
- C (withdrawn): `../code/run_c.py` driving `../code/mcmc.c`
  (original kernel). Chain seeds are recorded per chain in
  `c_chain_configs.json` / `c_sens4d_chain_configs.json` (derived
  from `SeedSequence(20261212 + 1)`, resp. `+ 777` for the
  sensitivity grid, spawned in grid order; the recorded integer
  seeds in the JSON are authoritative).
- D/E (withdrawn): `../code/run_de.py`, seeds
  `SeedSequence(20261212 + 2).spawn(...)` in job order, applied to
  Experiment C snapshots.
- Figures from these data: see `../figures/README.md` (figC/figDE
  there are withdrawn; do not confuse `../figures/figC_beta_scan.png`
  with the corrected same-named figure in `../paper-epjplus/`).

## File formats

- `*_summary.csv` / `*_pooled.csv` / `*_by_chain.csv`: one row per
  (experiment parameters, chain) or pooled over chains, as the
  column names state. Observable columns (`ordering_fraction`,
  `d_mm`, `d_interval`, `link_fraction`, `a0`..`a3`, `m1`, `m2`,
  `height`, `width`, `heterogeneity`, `nonlocal_C`, interval counts
  `N1`..`N4`, `action_bdg2`, `action_density`, ...) are defined in
  `../protocol.md` §1 and implemented in `../code/causal.py:panel`.
  `*_mean`/`*_sd`/`*_sem`/`*_nvalid` are over replicates;
  `*_tau_*`/`*_ess` are autocorrelation time / effective sample size
  diagnostics for the (withdrawn) chains.
- `ab_raw.csv`: one row per replicate configuration (A and B),
  with `experiment`, `d_true` (A) or `K` layers (B), `N`, `rep`,
  `seed_index`, and the observable panel.
- `c_series/N{N}_b{beta}_{empty,chain}.csv`: per-record time series
  of one withdrawn chain; the matching `.snap` file holds snapshots.
  `c_series/sens4d_N128_b{beta}_empty.*` is the BDG4 sensitivity set.
- `*.snap` snapshot encoding: repeated blocks of a header line
  `SNAP <proposal>` followed by `N` lines of hex future-bitsets, one
  line per element `i`: concatenated 64-bit words (word 0 first,
  `%016llx` each, 4 words = 256 bits), where bit `j` of word `w`
  set means element `i` precedes element `64w + j` (relation matrix
  row `i`). Parser: `parse_snapshots` in `../code/run_c.py`.
  The same encoding is used for `--init-file` inputs in the
  corrected code (`../revised-run/data/init_*.txt`, which may omit
  the `SNAP` header; the reader skips to the first hex line).
- `c_chain_configs.json` / `c_sens4d_chain_configs.json`: per-chain
  `N`, `beta`, `init` (`empty`/`chain`), `action_dim` (2 or 4),
  `proposals`, `burnin`, `seed`, `tag`.
- `de_candidate_record.json`: candidate-retention checks per β for
  the withdrawn D/E analysis (`retained_betas` is empty).
- `c_run.log` / `de_run.log`: console logs of the withdrawn runs,
  kept as provenance.

## What is not here

Corrected-kernel β-scan and Wang–Landau data: `../revised-run/data/`
(see its README for seeds and the window/job lists).
Exact-enumeration verification: `../fix-run/data/`.
Screening-study data: the companion repository
[causal-set-screening-data](https://github.com/cgrjfk/causal-set-screening-data).
