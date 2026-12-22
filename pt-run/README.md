> **WITHDRAWN (2026-12-22 kernel correction):** this draft predates the
> corrected addable kernel; its dynamical/PT numbers are withdrawn.
> Use `paper-ijmpa-revised-v2/`, `fix-run/`, and `revised-run/` instead.

# Parallel tempering follow-up

A parallel-tempering (replica exchange) follow-up run to test whether the
metastability / lack of equilibration at β≥0.2 found in the original
benchmark (`../report.md`) changes under enhanced sampling. The model,
moves, and observable definitions are identical to those of the original
benchmark (`../protocol.md` §1/§4): naturally labeled posets, 2D BDG
S=N−2N1+4N2−2N3, weight exp(+βS), and add-relation / remove-cover-relation
moves with a Hastings correction.

## Files

- `pt-report.md` — report in Chinese (conclusions, tables of numerical
  results, comparison with the original results)
- `code/pt.c` — PT version of the MCMC (the within-replica moves are the
  same as in `../code/mcmc.c`; the acceptance rate for exchanges between
  adjacent replicas is min(1, exp((β_i−β_{i+1})(S_{i+1}−S_i))), satisfying
  detailed balance for the product measure)
- `code/run_pt.py` — production run (seed, ladder, and number of steps: see
  `data/pt_configs.json`)
- `code/analyze_pt.py` — summary / ESS / agreement between the two
  initializations / snapshot panel / branch thermodynamic integration /
  figure generation
- `code/causal.py` — original observable panel (copied unchanged from
  `../code/causal.py`)
- `data/series/`, `data/swaps/`, `data/snapshots/` — raw series, exchange
  statistics, snapshots
- `data/pt_summary_by_init.csv`, `data/pt_agreement.csv`,
  `data/pt_snapshot_panel.csv`, `data/pt_swap_summary.csv`,
  `data/pt_vs_original.csv`, `data/pt_branch_TI.csv` — analysis tables
- `figures/` — β scan, exchange-rate, and two-initialization disagreement
  figures

## Reproduce

```bash
cd pt-run
python3 code/run_pt.py        # production run (about 40 minutes wall-clock, shared CPU)
python3 code/analyze_pt.py    # analysis and figure generation
```

Master seed 20261213. The original `../data/` is not overwritten.
