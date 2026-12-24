# Screening Dynamics for a Manifold Phase in Causal Sets: A Negative Result in the Naturally Labelled Ensemble

Manuscript (2026-12-24), Guorui Chen. Article-class reading version in
`main.tex` / `main.pdf`; the EPJ Plus submission version (sn-jnl) is
prepared separately from the same text.

Combines: (1) four rounds of screening generalized interval-abundance action
parameters for a stable manifoldlike phase, (2) a dimension-estimator
benchmark including a spectral-dimension calibration failure, and (3) the
BDG2/BDG4 metastable-branch atlas in the unrestricted ensemble. Includes a
section documenting the failure and correction of the mu-umbrella
free-energy estimates used in earlier internal reports, and a counting bound
on what relabelling to the unlabelled (isomorphism-class) measure alone can
change.

Status: submission package prepared, not yet submitted.
Data and scripts: https://github.com/cgrjfk/causal-set-screening-data
Figures: `fig-conditional.pdf`, `fig-benchmark.pdf`,
`causal-set-bdg-phase-diagram-f-beta.png`,
`causal-set-bdg-phase-diagram-deltaS-beta.png`.
`make_figures.py` regenerates only `fig-conditional.{pdf,png}` and
`fig-benchmark.{pdf,png}` (from the tables in `main.tex`); it does not
produce the two BDG phase-diagram PNGs. Those are copied artifacts from
the BDG phase-diagram run: `causal-set-bdg-phase-diagram-f-beta.png` is
the output of `scripts/figures.py` in the screening-data repository
(also under `scripts/bdg-phase-diagram-2026-12-24/` there) run on that
run's `scan_summary.json`, while no generating script for
`causal-set-bdg-phase-diagram-deltaS-beta.png` is included in either
repository copy (its underlying branch data are in the same
`scan_summary.json` in screening-data; see the BDG phase-diagram report
there).
