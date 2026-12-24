# Causal-set research programme

Manuscripts, formalisations, and reproducible numerical work by Guorui Chen
on target-blind continuum emergence in causal set quantum gravity.

## ⚠️ Kernel correction (2026-12-22)

The original MCMC kernel is irreversible (closure-add / cover-remove with
count-ratio Hastings); detailed balance does not hold and **all dynamical
numbers from the old kernel are withdrawn**, including the
parallel-tempering conclusions. The corrected addable kernel,
exact-enumeration verification, and re-measurement are in `fix-run/` and
`revised-run/`; the corrected manuscript is in `paper-epjplus/`.
Calibration/protocol results are unaffected. Earlier drafts and withdrawn
material were removed from the tree on 2026-12-24 and remain available in
the git history for provenance; they must not be used.

## Current manuscripts

- `paper-epjplus/` — *Target-Blind Continuum Emergence in Causal Set
  Quantum Gravity: A Falsifiable Phase, Crossover, and
  Renormalization-Group Program* (EPJ Plus submission version,
  manuscript EPJP-D-26-09505, under review).
- `paper-lean-pipeline/` — *Machine-Checked Components of a Target-Blind
  Causal-Set Research Pipeline: Protocol, Screener, and Sampler in Lean 4*
  (submission package prepared; **not yet submitted**, no manuscript
  number; replaces the earlier separate sampler and protocol drafts,
  neither of which was submitted).
- `paper-screening/` — *Screening Dynamics for a Manifold Phase in Causal
  Sets: A Negative Result in the Naturally Labelled Ensemble* (submission
  package prepared; **not yet submitted**, no manuscript number). Its
  data live in the companion repository
  [causal-set-screening-data](https://github.com/cgrjfk/causal-set-screening-data).

## Code and data

- `lean-kernel/` — Lean 4 formalisation of the corrected sampler kernel
  (detailed balance, stationarity), with CI.
- `lean-protocol/` — Lean 4 formalisation of the protocol types and the
  manifoldlikeness screener, including `violations/` regression tests.
- `fix-run/` — kernel correction: irreversibility diagnosis, corrected
  addable kernel, exact-enumeration verification, C-vs-exact matrix check.
- `revised-run/` — corrected-kernel re-measurement (beta scan + windowed
  Wang–Landau summary data) backing the main manuscript.
- `code/` — benchmark code (Python observables/sprinklings/controls, C MCMC,
  figure generation). `run_c.py` / `run_de.py` reproduce withdrawn
  old-kernel results only.
- `data/` — machine-readable benchmark outputs. ⚠️ **Mixed status:**
  calibration (A) and layered negative controls (B) are valid, but
  the β-scan cube, raw series/snapshots, 4D-action sensitivity, and
  RG diagnostics (C/D/E) are **withdrawn old-kernel material** kept
  for provenance only. See `data/README.md` for the per-file
  classification and data dictionary before using anything here.
- `figures/` — benchmark figures. ⚠️ figA/figB are valid and are the
  manuscript figures; `figures/figC_beta_scan.png` and
  `figures/figDE_rg_displacement.png` are **withdrawn**. Note the
  same-name fork: the current corrected-kernel figC is
  `paper-epjplus/figC_beta_scan.png`, a different file. See
  `figures/README.md`.
- `protocol.md` — preregistered benchmark protocol: definitions and choices
  fixed before the dynamical scan.

## Main findings (main manuscript)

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
- Withdrawn in full: all old-kernel dynamical numbers, parallel tempering,
  Experiments D/E coarse-graining displacements, and the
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
`python3 code/run_ab.py`, master seed 20261212.

Python dependencies (locally verified versions) are pinned in
`requirements.txt`. CI (`.github/workflows/`): `lean.yml` builds both
Lean formalisations, runs the protocol violation regression tests and
the exhaustive N≤7 check, and enforces an axiom whitelist
(propext/Classical.choice/Quot.sound) on the main theorems;
`checks.yml` compiles the C samplers, runs their selftests, the
C-vs-exact transition-matrix check, and the mpmath certificates;
`tex.yml` compiles the EPJ Plus manuscript (path-triggered).

## License

MIT (`LICENSE`, copyright Guorui Chen) for the author's own material
(manuscript text, Lean formalisations, code, data, figures). The
vendored Springer Nature template files (`sn-jnl.cls`,
`sn-mathphys-num.bst` in `paper-epjplus/` and `paper-lean-pipeline/`)
are third-party material under their own license statements and are
not relicensed by the MIT license; see `THIRD_PARTY_NOTICES.md` for
provenance, hashes, and the one recorded local modification.
