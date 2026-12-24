# Figures

> ## ⚠️ Same-name fork: `figC_beta_scan.png`
>
> There are **two different files** with this name in the repository:
>
> - `figures/figC_beta_scan.png` (this directory) — **WITHDRAWN**:
>   plotted from the original irreversible-kernel Experiment C data
>   in `../data/`.
> - `../paper-epjplus/figC_beta_scan.png` — **current**: the
>   corrected-kernel β-scan figure used in the EPJ Plus manuscript,
>   plotted from `../revised-run/data/` by
>   `../revised-run/code/make_fig.py`.
>
> They differ in content and size (checked 2026-12-24:
> this directory's copy 617123 bytes, SHA-256 prefix
> `0dcec52690fb739d`; the manuscript copy 208780 bytes, prefix
> `aad44b7bb6a55646`). Always check which directory a
> `figC_beta_scan.png` came from before using it.

## Per-figure status

| Figure | Content | Status |
|---|---|---|
| `figA_calibration.png` | Experiment A sprinkling calibration (dimension recovery) | **valid**; byte-identical to `../paper-epjplus/figA_calibration.png` (the manuscript figure) |
| `figB_layered_vs_sprinkling.png` | Experiment B layered negative controls vs sprinklings | **valid**; byte-identical to `../paper-epjplus/figB_layered_vs_sprinkling.png` (the manuscript figure) |
| `figC_beta_scan.png` | Experiment C β-scan, original closure-add kernel | **WITHDRAWN** (see fork warning above); not the manuscript figure |
| `figDE_rg_displacement.png` | Experiments D/E coarse-graining displacement | **WITHDRAWN**; no corrected counterpart (D/E were not rerun) |

Background: the original MCMC kernel is irreversible and does not
satisfy detailed balance (found 2026-12-22); all dynamical numbers
from it are withdrawn. See the root `README.md` and
`../data/README.md` for the full classification.

## Generation

- This directory's figures were produced by the `../code/make_figures*.py`
  scripts (`make_figures_v3.py` is the latest of the three) from the
  CSVs in `../data/`. Regenerating figC/figDE reproduces withdrawn
  material only.
- The current manuscript figC is produced by
  `../revised-run/code/make_fig.py` from the corrected-kernel scan
  summary (`../revised-run/data/scan_summary.csv`).
