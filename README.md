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
`revised-run/`, `paper-ijmpa-revised-v2/`, and `paper-epjplus/`. Calibration/protocol results
are unaffected. The original dynamical numbers are superseded; the corrected
version should be used.

## Contents

- `paper-revised/` — **withdrawn** earlier manuscript LaTeX sources
  (`main.tex`, `main-revtex.tex`) and `changelog.md`. Its dynamical and
  parallel-tempering numbers used the withdrawn kernel; do not use.
- `paper-ijmpa/` — **withdrawn** earlier IJMPA-format manuscript
  (`main-ijmpa.tex`); superseded by `paper-ijmpa-revised-v2/`.
- `protocol.md` — preregistered benchmark protocol: all definitions and
  choices fixed before the dynamical scan (BDG action dimension/sign,
  natural-labeling measure, MCMC moves, observable panel, candidate rule).
- `report.md` — **withdrawn** original Appendix A–E benchmark report
  (dynamical sections used the withdrawn kernel).
  `benchmark-readme.md` is the original benchmark description.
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
- `paper-epjplus/` — EPJ Plus (Springer Nature) formatting of the corrected
  manuscript, same science/numbers, Statements and Declarations added.

## Main findings

- Sprinkling calibration (Experiment A) and layered negative controls
  (Experiment B) pass cleanly: the observable panel recovers the input
  dimension and separates layered causal sets from sprinklings. These do
  not use the dynamical kernel.
- Corrected-kernel scan (`revised-run/`): at beta=0 the ordering fraction
  is f~0.32-0.39 at N=64 (not near-total order; the old f~0.99 was a
  kernel artefact). The action density rises steeply through
  beta~0.09-0.2, empty/chain initializations split there, and
  equilibration is not demonstrated. N=256 was not rerun, the candidate
  rule was not formally evaluated, and no candidate is retained by
  default.
- Windowed Wang-Landau at N=64 (26 windows, indicative only): equal-weight
  beta_c~0.166+-0.004 with an O(1) free-energy shoulder
  (Delta F~0.6-1.1 depending on 3-bin smoothing; see `revised-run/README.md`).
  Single window set, no independent-seed repeat, no finite-size scaling,
  truncated high-S tail: not evidence for a first-order transition.
- Withdrawn in full: all old-kernel dynamical numbers, parallel tempering
  (`pt-run/`), Experiments D/E coarse-graining displacements, and the
  four-dimensional-action check.

## Reproduce

Corrected-kernel work (C default mode is now `addable`; scripts pass it explicitly):

```sh
gcc -O2 -o fix-run/code/fix fix-run/code/fix.c -lm
gcc -O2 -o revised-run/code/wl revised-run/code/wl.c -lm
python3 fix-run/code/exact.py fix-run/data/exact.json  # exact enumeration, N in {3,5,6,7}
python3 fix-run/code/check_c_vs_exact.py  # production C kernel vs exact, N=7
bash revised-run/code/run_scan.sh      # beta scan, seed base 2026122200
bash revised-run/code/run_wlfull.sh    # WL main windows, beta=0
bash revised-run/code/run_wlhigh.sh    # WL high windows, beta=0
python3 revised-run/code/stitch_wl.py  # sequential mean-offset stitching
```

See `revised-run/README.md` for exact per-job commands, seeds, and the
smoothing disclosure. Calibration/controls (kernel-independent):
`python3 code/run_ab.py`, master seed 20261212. The old
`code/run_c.py`, `code/run_de.py`, `--sensitivity4d`, and `pt-run/`
commands reproduce **withdrawn** old-kernel results only.

## Note on binary files

The revised manuscript figures are in `paper-ijmpa-revised-v2/figures/`
(figC regenerable via `revised-run/code/make_fig.py`, repo-relative paths),
so a clone compiles `paper-ijmpa-revised-v2/main-ijmpa.tex` directly.
Older compiled PDFs (`paper-revised/main.pdf`, `paper-revised/main-revtex.pdf`,
`paper-ijmpa/main-ijmpa.pdf`)
and older PNG figures (`figures/`, `paper-revised/figures/`, `pt-run/figures/`)
are included in the tree as historical record; they predate the kernel
correction and their dynamical content is withdrawn (see above). The revised
manuscript's compiled PDF is not committed; build it from
`paper-ijmpa-revised-v2/main-ijmpa.tex`. Build artifacts (`.pyc`, compiled
executables) are excluded.

