# Target-Blind Continuum Emergence in Causal Set Quantum Gravity

Paper, reproducible numerical benchmark, and parallel-tempering follow-up for
*Target-Blind Continuum Emergence in Causal Set Quantum Gravity: A Falsifiable
Phase, Crossover, and Renormalization-Group Program* (Guorui Chen).

## ⚠️ Kernel correction (2026-12-22)

The original MCMC kernel is irreversible (closure-add / cover-remove with
count-ratio Hastings); detailed balance does not hold and **all dynamical
numbers from the old kernel are withdrawn**, including the parallel-tempering
conclusions below. The corrected addable kernel, exact-enumeration
verification, re-measurement, and revised manuscript are in `fix-run/`,
`revised-run/`, and `paper-ijmpa-revised-v2/`. Calibration/protocol results
are unaffected. The original dynamical numbers are superseded; the corrected
version should be used.

## Contents

- `paper-revised/` — revised manuscript LaTeX sources (`main.tex`,
  `main-revtex.tex`, REVTeX/PRD two-column) and `changelog.md`. The
  manuscript now integrates the parallel-tempering follow-up (barrier
  quantification, branch free energies) and 40 references.
- `paper-ijmpa/` — IJMPA submission version of the manuscript
  (`main-ijmpa.tex`, 26 pages, official World Scientific class; figures
  shared from `paper-revised/figures/`).
- `protocol.md` — preregistered benchmark protocol: all definitions and
  choices fixed before the dynamical scan (BDG action dimension/sign,
  natural-labeling measure, MCMC moves, observable panel, candidate rule).
- `report.md` — Chinese report of the original Appendix A–E benchmark.
  `benchmark-readme.md` is the original benchmark description and data
  inventory.
- `code/` — benchmark code (Python observables/sprinklings/controls, C MCMC
  with Hastings correction, figure generation).
- `data/` — machine-readable benchmark outputs (calibration, layered
  negative controls, β-scan cube, raw series/snapshots, RG diagnostics).
- `pt-run/` — parallel-tempering (replica-exchange) follow-up: code, data,
  and `pt-report.md`. (Old kernel; conclusions withdrawn.)
- `fix-run/` — kernel correction: irreversibility proof, corrected
  addable kernel, exact-enumeration verification.
- `revised-run/` — corrected-kernel re-measurement (beta scan + windowed
  Wang–Landau summary data).
- `paper-ijmpa-revised-v2/` — revised manuscript with corrected kernel
  and replaced dynamical numbers.

## Main findings

- Sprinkling calibration (Experiment A) and layered negative controls
  (Experiment B) pass cleanly: the observable panel recovers the input
  dimension and separates layered causal sets from sprinklings.
- The dynamical scan (Experiment C) equilibrates only for β ≤ 0.1, where
  typical configurations are near total order. For β ≥ 0.2 the ensemble is
  severely metastable; no β point passes the preregistered candidate rule,
  and no continuum limit or RG fixed point is found.
- Parallel tempering (`pt-run/`) does not equilibrate β ≥ 0.3 either: the
  two initializations remain fully separated (max |Δf| = 0.52) despite
  healthy replica-exchange acceptance rates — the barrier is in
  configuration space, not in the β ladder. Branch thermodynamic
  integration suggests the crystallized branch has far lower free energy,
  with a transition front near β ≈ 0.14–0.16. The negative conclusion
  stands and is strengthened; umbrella/Wang–Landau sampling or nonlocal
  moves would be the next step.

In summary, calibration and the negative controls pass; the dynamics at
β≥0.3 are not equilibrated; there is no continuum-limit/RG candidate; and
parallel tempering quantifies the barrier but does not remove the
metastability, so the negative conclusion stands and is strengthened.

## Reproduce

See `protocol.md` for definitions and seeds. In brief (Python 3 with
numpy/scipy/pandas/matplotlib; gcc):

```sh
python3 code/tests.py                  # sanity + detailed-balance tests
python3 code/run_ab.py                 # Experiments A/B
python3 code/run_c.py                  # Experiment C scan (compiles code/mcmc.c)
python3 code/run_c.py --sensitivity4d  # 4D-action sensitivity check
python3 code/run_de.py                 # Experiments D/E
python3 code/make_figures.py           # figures
cd pt-run && python3 code/run_pt.py && python3 code/analyze_pt.py
```

Master seeds: 20261212 (benchmark), 20261213 (parallel tempering).

## Note on binary files

Compiled PDFs (`paper-revised/*.pdf`) and PNG figures (`figures/`,
`paper-revised/figures/`, `pt-run/figures/`) are not included in this
repository push; build the PDFs from the LaTeX sources and regenerate the
figures with `code/make_figures.py` / `pt-run/code/analyze_pt.py`.
Build artifacts (`.pyc`, compiled executables) are likewise excluded.

The PDFs and PNGs are not included in this push and can be regenerated
from the LaTeX sources and figure scripts.
