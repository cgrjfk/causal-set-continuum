# Response to reviewer — Screening Dynamics for a Manifold Phase in Causal Sets: A Negative Result

> **HISTORICAL / SUPERSEDED — do not submit or cite as current.**
> This file is the point-by-point response to an external review of an
> earlier draft, kept as a record of that revision round. Everything
> version-specific in it has been superseded by the current manuscript
> (`main.tex` in this directory; article 18 pp., EPJ Plus submission
> version 20 pp.): the old title without the "in the Naturally Labelled
> Ensemble" qualifier, the 13 pp. draft and its section references, the
> earlier pass-rate bounds (now the hard-window block-count bound
> $P_{\rm pass}\lesssim2.5\times10^{-2}$ per size; see `main.tex`), the
> 883-file / private-repository / TODO statements about the data
> repository (now public, 888 files, including
> `scripts/detection_power.py`, `summary/detection_power_results.json`,
> and the restored `scanB_N64.json`),
> and the pre-merge Lean companion title (now "Machine-Checked Components
> of a Target-Blind Causal-Set Research Pipeline: Protocol, Screener, and
> Sampler in Lean 4"). Where this file and `main.tex` disagree, `main.tex`
> is authoritative.

We thank the reviewer for a careful and constructive report. We agree with
the overall assessment (major revision) and with essentially every specific
point. Below we respond point by point; section references are to the
revised draft (13 pp.). New computations were performed for points 1 and 5;
all other points are addressed by explicit downgrading of claims.

## 1. Equilibrium sampling in the conditional ensemble (most serious)

**Agreed, and now quantified.** Convergence of three initializations is not
proof of global equilibrium. New analysis of the stored chains
(Sec. 3.4, "How well is equilibrium established?"):

- Run parameters now stated: 4 replicas per run (identical target; we follow
  walker labels through swaps), 1000 discarded burn-in sweeps, 5000
  production sweeps recorded every 10 sweeps, snapshots every 25 sweeps
  (800/run, 12 runs = 9,600).
- Integrated autocorrelation times (Geyer initial positive sequence) for
  height/link fraction: τ ≈ 14–21 sweeps (N=64), ≈ 37–72 sweeps (N=128).
  Burn-in is ≳14τ; production spans ≳70τ.
- ESS (minimum over f, height, link fraction, N₂, summed over labels):
  ≈980–1180 per run at N=64; ≈270–830 at N=128.
- Split-half height means agree to ≤0.03; R̂ across all 12 chains
  (3 initializations × 4 labels) is 1.000–1.015.
- Zero-burn-in reruns (same sampler/windows, new seeds, recorded every
  sweep) quantify sprinkling collapse: all labels reach sustained
  height ≤3, link fraction >0.9 within 57–77 sweeps at N=128
  (19–137 at N=64); random-DAG initialization within 55–95 sweeps.
- Transitions: in production at N=128, zero of 2000 records per run ever
  leaves the KR region (height ≥4 or link fraction <0.9); no
  KR↔manifold transition was ever observed, so no transition rate can be
  estimated — now stated explicitly.
- We now distinguish claims (A) not observed / (B) equilibrium probability
  very small (conditional on sampled basin dominance) / (C) no metastable
  basin (**not** established), and assign evidence levels accordingly.
  "Not even a metastable basin" has been downgraded to "the manifoldlike
  region as entered from sprinklings is not metastable."
- Methods now states explicitly: detailed balance (Lean-proved) certifies
  the target distribution, not finite-time mixing at N=128.

## 2. Statistical meaning of 0/9,600

**Agreed.** Snapshots are correlated; the naive 3/9600 bound is withdrawn.
Scaling per-run minimum-observable ESS by the snapshot/record ratio gives a
conservative total ESS ≈ 3,700, hence P_pass ≲ 8×10⁻⁴ (95% one-sided) for
claims (A)/(B). We note within-basin ESS does not measure basin-hopping.

## 3. N=64 → 128 extrapolation

**Agreed.** λ_c(N) "falls faster than 64/N" is now labelled a two-point
observation, not an asymptotic law; thermodynamic-limit language removed;
H1/H3 verdicts scoped to sizes studied; N=192–256 checks listed as
desirable before any limit claim. We did not add a larger size in this
revision, preferring claim downgrade over an underpowered extra point.

## 4. BDG phase diagram claims

**Agreed.** Core claim restricted to "within the two sampled branches and
their reachable region, no manifoldlike phase"; explicit statement that
this is not a full equilibrium phase-diagram measurement and an unentered
basin is not excluded. "First-order" downgraded to "first-order-like
supporting evidence" for the sampled branches. β_sp ≠ β_c retained.

## 5. Estimator overfitting / adversarial controls; data and code

**Agreed, and tested.** 20 adversarial ensembles not used in panel design
or threshold setting (layered K=3,5,6,12 complete/probabilistic;
nonuniform-density latent d=4 clustered/gradient; latent d=3; interval
orders; 2D dominance + noise; perturbed product-of-chains; three-layer
KR-like; DAG-closure p=0.01/0.02/0.05), 48 samples each at N=64 and 128,
frozen thresholds. Findings (new Sec. 4.3):

- The bare minimal panel has a real hole: sparse DAG-closure orders
  mimicking height/link signature pass at FPR 0.71 (N=128) when undefined
  d_int is silently skipped by the score.
- The protocol rule "undefined d_int = explicit rejection" restores
  minimal-panel FPR to ≤0.10 (N=128) / ≤0.25 (N=64); residual cases are
  nonuniform-density latent-d4 orders, arguably borderline. Full panel
  FPR = 0 except latent-d4 clustered (0.06/0.23).
- Panel now described throughout as a manifoldlikeness **screen**, not
  three independent dimension measurements; height is a screening feature.
- Recommended panel amended to "d_int + height + link fraction **with
  finite d_int mandatory**."

**Data/code availability:** a Data and Code Availability section has been
added. Manuscript source is in the public repository
(github.com/cgrjfk/causal-set-continuum, paper-screening/); ESS and
adversarial-control scripts with result files accompany the draft. The full
≈375 MB run data are retained by the author; the public release format
(repository release asset vs. archive DOI) is marked TODO in the draft and
will be decided before submission — we do not commit in this draft to
releasing all raw data, but sampler/analysis code sufficient to reproduce
headline numbers from stored snapshots will be included in any release.

## 6. Measure precision

**Agreed.** A Scope paragraph now fronts the Introduction: the proposition
is that under the uniform base measure on naturally labelled posets,
interval-abundance actions do not overcome the KR entropy advantage at
N≤128 — not that causal set theory cannot produce 4D spacetime. O(N²)
entropy-gap statements are scoped to the naturally labelled measure;
unlabelled-measure reweighting remains an open lever (Discussion item 3).
Abstract and conclusion carry the same scoping, and the conclusion now
foregrounds the reviewer's formulation: **fixing the four-dimensional
ordering fraction does not imply four-dimensional manifold structure.**

## 7. Lean formalization scope

**Agreed** (as far as the received text goes): the Lean result certifies
detailed balance/stationarity of the corrected kernel; it does not certify
mixing, equilibration, or any physics conclusion. This is now stated in
Methods and reflected in the claim downgrades above.

## Remaining known limitations (unchanged, stated in draft)

Equilibrium β_c unmeasured (μ-umbrella ΔF falsified, Sec. 6); strong-coupling
dense branch sampling-inaccessible; N≤128; references marked TODO-verify
to be completed from primary sources before submission.

---

# Response to second-round review (2026-12-24)

## 1. ESS bound for the pass rate — fixed as requested
Agreed: continuous-observable ESS need not equal rare-event indicator ESS,
and the indicator is identically zero so its autocorrelation cannot be
estimated. The draft now (i) relabels 8×10⁻⁴ as an observable-ESS
approximation, not a strict confidence bound; (ii) block-bootstraps the
continuous observables (implied ESS stable within a factor ≲1.4 across
block lengths 100–1000 sweeps); and (iii) derives a block-count zero-event
bound for the indicator itself under an explicit block-independence
assumption: P_pass ≲ 6×10⁻³ at block length 500 sweeps (480 blocks;
3.1×10⁻³ at 250, 1.3×10⁻² at 1000; 1.3×10⁻² per size at 500). The abstract
now quotes the block bound. Also clarified: the four same-target replicas
are effectively parallel chains — swaps permute labels and give no
parallel-tempering benefit.

## 2. Hard-window ergodicity — exact small-N check added
Enumerated all naturally labelled posets at N=5/6/7 (357 / 4,824 / 96,428)
and built the window-constrained move graph: every tested window of width
≥1 relation (near f≈0.09 and f≈0.25, widths 1–4) is a single connected
component, as is the full space. Noted the granularity caveat (production
window width is 162 relations at N=128 but <1 relation at N≤7, so no exact
small-N analogue), production-size boundary behaviour (no freezing), and
that this is evidence against window-induced disconnection, not a proof of
ergodicity at N=64–128; claim (C) remains not established.

## 3. Data release — repository created
Dedicated repository github.com/cgrjfk/causal-set-screening-data now holds
scripts, summary tables, and round reports (883 files, MIT), private during
drafting and to be made public at submission; raw ~375 MB snapshots are
regenerable from scripts/parameters and not in git history. The availability
paragraph is updated and its TODO removed (reference TODO-verify items
remain). The BDG section is retitled "metastable-branch atlas" throughout.

## Round 3

### 1. Per-size pass-rate bounds
Agreed: N=64 and N=128 are different distributions and need not share a
pass probability. The abstract and §3.4 now quote the block-count bound
per size (P_pass ≲ 1.3×10⁻² at each of N=64 and N=128 separately,
L=500 sweeps) as the defensible bound; the pooled 6×10⁻³ is retained
only as a pooled estimate under an explicit common-P_pass assumption,
not as a bound holding at each size.

### 2. Global equilibrium at N=128
Acknowledged as the main scientific limitation, not fixable by wording:
detailed balance, small-N connectivity, and within-basin diagnostics do
not prove global ergodicity or bound a hidden basin's weight. Claims
(A)/(B)/(C) grading retained; (C) not established. No further parameter
scanning added; a cross-basin method is future work.

### 3. References and data
All TODO-verify items resolved against publisher/arXiv records:
Cunningham & Surya, Class. Quantum Grav. 37, 054002 (2020),
arXiv:1908.11647, doi:10.1088/1361-6382/ab60b7 (sample-space description
now stated explicitly). Primary references added and cited in text:
Kleitman–Rothschild (Trans. AMS 205, 205–220, 1975); Benincasa–Dowker
(PRL 104, 181301, 2010) and Dowker–Glaser (CQG 30, 195016, 2013) for
BDG; Myrheim (CERN TH-2538, 1978) and Meyer (Order 10, 227–237, 1993)
for Myrheim–Meyer; Sorkin (Lectures on Quantum Gravity, Springer 2005,
pp. 305–327; gr-qc/0309009) and Reid (PRD 67, 024034, 2003) for
midpoint scaling; Ambjørn–Jurkiewicz–Loll (PRL 95, 171301, 2005) for
spectral dimension. Data repository remains private during drafting and
will be made public at submission; raw ~375 MB snapshots regenerable
from released scripts/parameters.
