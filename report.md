> **WITHDRAWN (2026-12-22 kernel correction):** this draft predates the
> corrected addable kernel; its dynamical/PT numbers are withdrawn.
> Use `paper-ijmpa-revised-v2/`, `fix-run/`, and `revised-run/` instead.

# Appendix A Minimal Numerical Benchmark Report (Pilot)

Paper: *Target-Blind Continuum Emergence in Causal Set Quantum Gravity* (Guorui Chen)
Run date: 2026-12-12. Master seed 20261212. All implementation choices were fixed in
`protocol.md` before the dynamical scan was run (including one pre-scan addendum; see §7, Deviations).

**One-sentence conclusion**: The pipeline itself works — sprinkling calibration accurately recovers the dimension, and the layered negative controls are cleanly
separated; but the dynamical scan is severely metastable and unequilibrated for β≥0.2, and under the pre-registered candidate rule **no
β point is retained**, so this pilot has not found, and cannot claim to have found, a continuum limit or an RG fixed point. Its most valuable
output is that it quantifies the metastability and exposes several definitional gaps in the paper that must be filled in (BDG dimension/sign,
measure, and observable details).

## 1. Methods (Summary; See protocol.md for Details)

- Observable panel (relabeling-invariant, intrinsic): ordering fraction f, Myrheim–Meyer dimension d_MM
  (inverting f(d)=Γ(d+1)Γ(d/2)/(2Γ(3d/2)), with f(2)=0.5 and f(4)=0.1 verified), interval abundances
  a0..a3 and interval moments m1,m2, interval dimension estimator d_int (inversion of the internal ordering fraction of intervals
  with ≥16 interior points), height h / Mirsky rank width w, rank-band heterogeneity H (a concretization of eq.18 of the paper), and
  the nonlocal diagnostic C_NL = internal ordering fraction of long intervals − global f. Quantities not defined in the paper are all given
  precise definitions in protocol.md §1.
- **Key ambiguity (a gap in the paper)**: Appendix C does not state whether the BDG action is 2D or 4D, or how the Euclidean weight sign corresponds.
  The main scan in this pilot selects the **2D BDG** action, S=N−2N1+4N2−2N3, with weight **exp(+βS)**
  (i.e., S_E=−S_BDG in the paper's notation); the reasons are that the β grid 0–0.8 matches the 2D finite-size
  precedent cited in the paper, and that the opposite sign would exponentially favor the layered sector, contradicting the entropy-suppression narrative. A small 4D-action
  sensitivity check was also performed (§5).
- MCMC: naturally labeled posets (relations only for i<j), uniform counting measure; moves add a relation (transitive closure)
  on a uniformly chosen incomparable pair with probability 1/2, or delete a uniformly chosen cover relation, with a
  proposal-count Hastings correction. Detailed balance (β=0,0.4, maximum error ~1e-16) and connectivity were verified by brute force over all 40 naturally labeled posets at N=4. Measure limitation: unlabeled posets are weighted by their number of natural
  labelings, not by the unlabeled counting measure.
- Scale: A, 240 configurations; B, 320 configurations (20 realizations per group); C, 90 chains in total
  (N∈{64,96,128,192,256} × β∈{0,0.1,…,0.8} × the two extreme initializations, empty/chain),
  with 23.4 million proposals in total (300,000 per chain for N≤128, 200,000 per chain for N≥192, burn-in 25%);
  D/E perform p=1/2 thinning and rank-stratified blocking on N=256 snapshots, 4 repetitions each.
  Wall-clock times: A/B about 4 minutes 8 seconds, C about 8 minutes 0 seconds, D/E about 8 seconds, 4D sensitivity about 15 seconds
  (4-core machine, shared CPU of about 1.5 cores).

## 2. Experiment A: Sprinkling Calibration — Passed

Faithful sprinkling in an Alexandrov diamond, d∈{2,3,4}, N∈{128,256,512,1024}, 20 realizations per group.

| True d | N=128 d_MM | N=1024 d_MM (bias) | N=1024 d_int (bias) | N=1024 f |
|---|---|---|---|---|
| 2 | 2.035 | 2.004 (+0.004) | 2.004 (+0.004) | 0.499 |
| 3 | 2.935 | 2.993 (−0.007) | 3.003 (+0.003) | 0.230 |
| 4 | 4.018 | 3.996 (−0.004) | 4.022 (+0.022) | 0.101 |

- At N=1024 the standard deviations of d_MM are 0.026 (d=2), 0.029 (d=3), and 0.095 (d=4), respectively;
  all biases are smaller than 1 standard deviation. The finite-size drift (mean d_MM at N=1024 minus that at N=128) is
  −0.031, +0.058, −0.023, with no evidence of monotonic systematic drift.
- The correlation coefficients between d_int and d_MM at N=1024 are 0.72 (d=2), 0.26 (d=3), and 0.54 (d=4):
  the two are correlated but not redundant; the full covariance table is in `data/a_covariance_long.csv`.
- The mean of C_NL lies within ±0.01 for all (d,N) and tends to 0 as N grows (at N=1024,
  |mean|≤0.003), consistent with the expectation for a "uniform continuum-like ensemble"; calibration passes.
- Weakness: the rank-band heterogeneity H is large and non-monotonic for d=4 sprinkling (0.90 at N=128, 0.26 at N=1024),
  indicating that this concretization is sensitive to the diamond boundary/rank-band partition and is **not suitable as a standalone uniformity criterion**; if eq.18 is retained in the paper, it needs a more careful subregion construction or a calibration subtraction first.

Figure: `figures/figA_calibration.png`. Raw data `data/ab_raw.csv`,
summary `data/a_calibration_summary.csv`, drift `data/a_finite_size_drift.csv`.

## 3. Experiment B: Layered Negative Controls — Cleanly Separated

Complete multipartite orders (smaller layer index precedes larger layer index), balanced K∈{4,8,16} (occupancy is deterministic, so observable
variances are strictly zero, as reported) plus one pre-registered unbalanced variant (K=8, occupancy probabilities ∝
[8,4,2,1,1,2,4,8]). At N=1024:

| Ensemble | f | d_MM | d_int | h | Action density S/N |
|---|---|---|---|---|---|
| Sprinkling d=4 | 0.101 | 4.00 | 4.02 | 9.95 | −17.8 |
| Layered K=4 | 0.751 | 1.44 | 2.52 | 4 | −383 |
| Layered K=8 | 0.876 | 1.21 | 1.51 | 8 | −223 |
| Layered K=16 | 0.938 | 1.10 | 1.22 | 16 | −119 |
| Layered unbalanced | 0.814 | 1.32 | 1.48 | 8 | −191.9 |

The ordering fraction, d_MM, and h/w all completely separate the layered ensembles from sprinkling at any dimension (no overlap);
C_NL for the layered ensembles is −0.42…−0.07, also separated from the ~0 for sprinkling. Note that d_int gives a
"fake dimension" of 1.2–2.5 for the layered ensembles, so looking at the interval estimator alone would be misleading — exactly the
reason the paper emphasizes a multi-observable panel, and this pilot reproduces that point. The layered action density is extremely negative, self-consistent with the sign choice under which exp(+βS) suppresses the layered sector.

Figure: `figures/figB_layered_vs_sprinkling.png`. Summary `data/b_layered_summary.csv`.

## 4. Experiment C: Dynamical Scan — Metastable and Unequilibrated for β≥0.2

- **β=0 and 0.1**: the two initializations agree (seed difference |Δf|≤0.001), ESS(action)≥129,
  acceptance rates 0.65–0.81. But typical configurations have f≈0.97–0.99, d_MM≈1.01–1.05, and large height
  (h≈156 at N=256): the uniform naturally labeled measure itself overwhelmingly favors near-total-order configurations.
  This is a direct consequence of the measure choice (natural-labeling multiplicity), and the paper must specify the measure explicitly, otherwise
  the "β=0 baseline" has no physical meaning.
- **β≥0.2**: the action density jumps up (the pooled mean at N=256 jumps from 1.70 at β=0.1 to
  15.7 at β=0.2 and 30.2 at β=0.8), but the two chains head to completely different metastable states: the empty initialization reaches
  a high-action, low-height crystalline/layered-like configuration (N=256, β=0.8: S/N=54.1, f=0.484,
  h=9, d_MM=2.04, d_int=3.44 — the two dimension estimators contradict each other); the chain initialization is trapped in
  a near-total-order state (f=0.994, S/N=6.28, h=133). The maximum seed difference is |Δf|=0.52,
  the median ESS(action) for β≥0.2 is only 4.4, and autocorrelation times reach tens of thousands of proposals.
  The pooled bimodality coefficient BC is generally >0.95 for β≥0.3, but this is mainly an artifact of splicing the two metastable chains together
  and **cannot** be taken as evidence for a first-order phase transition — exactly the single-observable trap warned against in the protocol.
- Therefore: there is indeed a sharp change near β≈0.2 (action jump, acceptance rate falling from 0.65 to ~0.04,
  onset of hysteresis), qualitatively compatible with the known 2D causal-set phase-transition picture; but at this pilot's chain lengths and
  with this move set, no "equilibrium mean" for β≥0.2 is trustworthy, pooled means are merely averages of two metastable chains,
  and the figure marks the two N=256 chains separately. Parallel tempering was not performed (a trade-off stated in advance in the protocol);
  it is a necessity for the next step, not an optional optimization.
- Finite size: for β≤0.1, f approaches 1 and d_MM approaches 1 as N grows; for β≥0.3, the empty initialization's
  d_MM grows with N (β=0.8: 1.70 at N=64, 2.04 at N=256), but metastability also
  worsens with N, so no finite-size scaling conclusions can be drawn.

Figure: `figures/figC_beta_scan.png`. Data: `data/c_cube_by_chain.csv` (per chain),
`data/c_cube_pooled.csv` (pooled + hysteresis/bimodality diagnostics), `data/c_action_histograms.csv`,
raw series and snapshots in `data/c_series/`, snapshot panel `data/c_snapshot_panel.csv`.

## 5. 4D Action Sensitivity Check (Not a Main Result)

N=128, empty initialization, 100,000 proposals per chain: from β=0.1 onward the action density jumps to ~84–115,
f drops to 0.35–0.49, d_MM≈2.0–2.5, and height is 6–8. The qualitative picture is the same as in 2D (a crystalline-like
high-action phase, ESS of only 3–5, unequilibrated), and the dimension estimates remain far from 4. This indicates that the conclusions are insensitively "not optimistic" with respect to the BDG
dimension choice, but it is only a small single-seed check and cannot substitute for a 4D main scan.

Data: `data/c_sens4d_cube_by_chain.csv`.

## 6. Experiments D/E: No Candidate Points, Diagnostic-Mode RG

The pre-registered candidate rule (N=256: d_MM∈[1.5,6] for both chains, f∈[0.02,0.6], seed |z|<3,
acceptance rate >0.01, ESS>50) **fails at all β** (recorded item by item in
`data/de_candidate_record.json`). Per the protocol, explicitly labeled diagnostic RG displacements were nevertheless performed at β∈{0,0.2,0.4,0.6,0.8}
(snapshots come from a mixture of the two metastable chains, which must be kept in mind when interpreting them).

- Random thinning (D): Δf lies in −0.0006…+0.0003 and Δd_MM in −0.0006…+0.0010,
  i.e., the ordering fraction and MM dimension are almost unchanged under one coarse-graining step — largely a trivial consequence of thinning
  preserving the related-pair probability, **not evidence for a fixed point**.
- Rank-stratified blocking (E): Δf is systematically +0.0023…+0.0032 and Δd_MM is
  −0.0042…−0.0075, differing from D in sign and order of magnitude. The two blockings disagree; by the paper's
  own standard, this itself is a result: universality has not been established.
- The normalized displacement norm is large at β=0 (D 6.95, E 5.51), driven mainly by the large displacement of h/w
  (the height of near-total-order configurations roughly halves after thinning), with an extremely small denominator (inter-snapshot SD);
  this metric is unstable for near-deterministic ensembles, and absolute displacements should be examined alongside it when reporting.
- β_eff projection (nearest match in f against the N=128 scan): Δβ_eff jumps around within −0.2…+0.2,
  and the scan f(β) is non-monotonic (a slight increase from β=0→0.1), so the projection is multivalued and ill-conditioned; the numbers serve only as a pipeline test
  and carry no physical interpretation.

Figure: `figures/figDE_rg_displacement.png`. Data: `data/de_rg_raw.csv`,
`data/de_rg_summary.csv`.

## 7. Limitations and Deviations (Honest List)

1. **Unequilibrated**: all chains for β≥0.2 are metastable, with single-digit ESS; no parallel tempering/
   multiple-histogram reweighting. All means for β≥0.2 describe metastable states, not equilibrium ensemble results.
2. **Measure**: the uniform naturally labeled measure ≠ the unlabeled counting measure; the β=0 baseline is dominated by labeling multiplicity.
   The paper needs to define μ(C) explicitly and discuss its physical motivation.
3. **BDG dimension/sign** is this pilot's choice, not given by the paper; 4D received only a small sensitivity check.
4. Width uses Mirsky rank width rather than Dilworth antichain width; heterogeneity subregions use rank bands, and the concretization
   affects the conclusions (the H problem in §2); d_int and d_MM are correlated, not independent evidence.
5. Deterministic occupancy in the balanced layered ensembles makes the balanced-group variances in B zero; the layered orders are complete multipartite orders,
   not the full range of entropy-dominated layered ensembles.
6. Deviations: proposals were increased 5-fold over the initial version of the protocol (pre-scan addendum, on the grounds that smoke tests
   showed slow mixing and speed allowed it; scan results had not been examined); snapshots were saved for all N (the initial version required only
   N≥192). The candidate rule, grid, and definitions were unchanged.
7. N≤256, single-step RG, Euclideanized ensemble: by the paper's own chain of logic, this pilot at most touches
   pipeline validation for Stage I–IV; Lorentzian continuation, universality, and Einstein dynamics are all untested.

## 8. Conclusions That Can and Cannot Be Drawn

Can be drawn: (i) the observable panel is well calibrated on sprinkling and separates the layered negative controls, and the Appendix A/B
pipeline is executable and reproducible; (ii) under this pilot's measure/move/sign choices, strong metastability and crystalline-like high-action configurations appear near β≈0.2, and no β point passes the pre-registered candidate rule;
(iii) the near-invariance of f and d_MM under one thinning step is trivial, and the two blockings disagree.

Cannot be drawn: existence or nonexistence of a continuum limit, four-dimensional emergence, an RG fixed point, the order of the phase transition, or any conclusion about the Lorentzian
theory. To move forward, the priorities are: specify the measure and BDG conventions → parallel
tempering or equivalent enhanced sampling with demonstrated equilibration → larger N and multi-step RG → only then discuss candidate phases.
