> **HISTORICAL PREREGISTRATION — kernel claim withdrawn (2026-12-22):**
> this protocol is kept unchanged as the historical preregistration record.
> The protocol framework itself (observable panel, candidate rule, seeds,
> stopping rules) remains valid, but the closure-add / remove-cover move set
> described below as "Hastings-correct" is **not** reversible and does not
> satisfy detailed balance; that claim and all dynamical numbers produced
> with it are withdrawn. The corrected addable kernel is in `fix-run/`,
> corrected results in `revised-run/`, and the revised manuscript in
> `paper-epjplus/`.
>
> **Path note (2026-12-24):** references below to `report.md` (and to
> recording file hashes in a README, from the pre-git delivery) point
> to files that are **not in the current repository tree**; they
> survive, if at all, only in git history. Current status and data
> classification live in the root `README.md` and `data/README.md`.
> The protocol text below is otherwise unchanged.

# Protocol — Appendix A minimal benchmark (fixed before dynamical scan)

Date fixed: 2026-12-12. Master seed: 20261212. Code version: files in `code/` as
delivered with this report (no git repository; record file hashes in README).
This protocol was written before running Experiment C. Experiments A/B definitions
below were also fixed before their production runs. Any deviation discovered during
execution is recorded in README.md / report.md, not silently edited here.

## 0. Paper ambiguities resolved here (paper gaps)

1. **BDG dimension and Euclidean sign are not stated in the paper.** Appendix C says
   "BDG-based Euclidean pilot scan", beta in [0,0.8], but does not say 2D or 4D BDG,
   nor the sign mapping between the Lorentzian BDG action and the Euclidean weight.
   Pilot choice (primary): **2D BDG action**
   `S_BDG^(2) = N - 2 N1 + 4 N2 - 2 N3`, where Nk = number of related pairs whose
   Alexandrov interval contains exactly k-1 interior elements (N1=links), with
   **Euclidean weight exp(+beta * S_BDG^(2))**, i.e. S_E = -S_BDG^(2) in the paper's
   exp(-beta S_E) convention. Rationale: beta grid 0-0.8 and the 2D finite-size
   precedent cited by the paper (refs [9,10]); with the opposite sign the layered
   sector (very negative S_BDG) would be exponentially *favoured*, contradicting the
   entropic-suppression narrative the scan is meant to follow up. This is a pilot
   convention, not a claim about the paper's intent. A smaller 4D-action sensitivity
   check (S_BDG^(4) = N - N1 + 9 N2 - 16 N3 + 8 N4, same sign convention, N=128 only,
   one seed/init) is run only if A-E complete; it is labelled sensitivity, not primary.
2. Height/width, heterogeneity subregions, nonlocal diagnostic, interval selection,
   layered occupancy/order rule, MCMC measure/moves, RG candidate rule, second
   blocking map, and coupling projection are underspecified; precise versions are
   fixed in sections 1-6 below.

## 1. Observable panel (relabeling-invariant, intrinsic)

Relation matrix R (strict order, R[i,j]=1 iff i precedes j). All observables are
functions of the isomorphism class only; algorithms may use a topological ordering
derived intrinsically (sorting by past-set size, which strictly increases along
relations).

- Ordering fraction: f = 2 * (#related unordered pairs) / (N(N-1)).
- Myrheim-Meyer dimension d_MM: numerical inversion of
  f(d) = Gamma(d+1) Gamma(d/2) / (2 Gamma(3d/2)), d in [0.01, 1000], Brent root-find
  on log d. Checks: f(2)=0.5, f(4)=0.1.
- Interval counts: for each related pair, interior count m = |(i,j)|.
  Abundances a_k = fraction of related pairs with m=k, k=0,1,2,3 (a_0 = link fraction).
  Interval moments (paper eq. 17 with |I| := interior count m, I(C) := all related
  pairs): m1 = mean(m/N), m2 = mean((m/N)^2). Also record mean((m+2)/N).
- Interval dimension estimator d_int: aggregate ordering fraction inside intervals
  with m >= 16: f_int = 2 * sum_{intervals} (#related pairs strictly inside) /
  sum m(m-1); d_int = f^{-1}(f_int). NaN if fewer than 10 such intervals.
  (Correlated with d_MM by construction; reported as a second estimator, not as
  independent evidence.)
- Height h: longest chain length (number of elements). Width w: **Mirsky rank width**
  = maximum population of a height-rank level (rank = longest chain ending at the
  element). This is a precise intrinsic width proxy, not the Dilworth antichain width.
  Ratio h/w.
- Heterogeneity H: partition elements into 4 rank bands by
  band = min(3, 4*(rank-1)//h). For bands with >=16 elements compute the induced
  subposet ordering fraction O_a; H = Var_a(O_a) / mean_a(O_a)^2 (population
  variance over bands; paper eq. 18). H=0 if mean=0; NaN if <2 valid bands.
  Also record degree heterogeneity CV^2 of normalized total degree
  u_x = (|past(x)|+|future(x)|)/(N-1) as a secondary diagnostic.
- Nonlocal correlation diagnostic C_NL: f_long - f, where f_long is the aggregate
  ordering fraction inside intervals with m >= max(16, N/8) (same aggregation as
  d_int). NaN if fewer than 10 such intervals. Interpretation: long-interval internal
  order vs global order; zero (up to finite-size bias calibrated in A) for a
  homogeneous continuum-like ensemble.

## 2. Experiment A — sprinkling calibration

Faithful Poisson sprinklings conditioned on N: iid uniform points in the Alexandrov
diamond between (-1/2,0) and (+1/2,0) in d-dimensional Minkowski space (rejection
sampling from the bounding box/ball), relation = causal precedence.
d in {2,3,4}, N in {128,256,512,1024}, 20 independent realizations each.
Seeds: numpy SeedSequence(20261212) spawned deterministically per (experiment,
config, realization) in a fixed enumeration order recorded in code.
Outputs: per-realization panel (raw CSV); per-(d,N) mean/SD/SEM, d_MM bias
(mean - d), variance, finite-size drift (mean at N=1024 minus N=128, and slope vs
log N), and pairwise covariance matrix of the main panel (long-format CSV).

## 3. Experiment B — layered negative controls

Same N grid, 20 realizations each. Order rule: x precedes y iff layer(x) < layer(y)
(complete multipartite order). Balanced: K in {4,8,16}, layer sizes differ by at
most 1 (deterministic occupancy; realizations differ only by labeling, so observable
variance is exactly zero — reported as such). Unbalanced variant (preregistered):
K=8, each element assigned independently to a layer with probabilities proportional
to [8,4,2,1,1,2,4,8]. Same observable panel. Separation vs sprinklings is quantified
at each N (difference in means for f, d_MM, h/w; effect size where variance > 0).

## 4. Experiment C — dynamical scan (primary: 2D BDG, weight exp(+beta S))

- Grid: N in {64,96,128,192,256}, beta in {0.0,0.1,...,0.8}, 2 independent chains
  per point: chain A initialized as antichain (empty order), chain B as total order
  (chain). Extreme initializations double as a hysteresis/metastability diagnostic.
- State space / measure: **naturally labeled posets** on labels 0..N-1 (relations
  only i<j, transitive), uniform counting measure mu(C)=1 per labeled poset.
  Limitation: unlabeled posets are weighted by their number of natural labelings;
  this is not the unlabeled counting measure.
- Moves (Hastings-correct): with probability 1/2 propose *add*: choose uniformly
  among A = #incomparable label-ordered pairs (i<j, unrelated), add i<j with
  transitive closure; with probability 1/2 propose *remove*: choose uniformly among
  L = #cover relations (links), delete that single relation (validity: removing a
  cover relation preserves transitivity). If the chosen move class is empty, the
  proposal is a self-loop rejection. Acceptance:
  add: min(1, exp(beta*dS) * A / L'), remove: min(1, exp(beta*dS) * L / A'),
  where primed counts are in the proposed state. (q-ratio: (1/2)/L' divided by
  (1/2)/A, etc.) Ergodicity: add/remove-cover moves connect the natural-labeling
  state space (build up / tear down link by link); verified by brute-force detailed
  balance on all naturally labeled posets at N=4 in tests.
- Implementation: C program (`code/mcmc.c`, gcc -O3), bitset relation matrices,
  action recomputed from interval counts with early exit at interior count >3,
  splitmix64/xoshiro-style RNG seeded per chain (seed recorded in output metadata).
- Scale (pilot, fixed here): proposals per chain = 60000 for N<=128, 40000 for
  N in {192,256}; burn-in = first 25% of proposals (recorded but excluded from
  equilibrium summaries); scalar series recorded every 100 proposals (action,
  action density, ordering fraction, links, height, cumulative acceptance);
  relation-matrix snapshots every 5000 proposals after burn-in for N>=192 chains
  (for D/E), at most the last 8 per chain retained by analysis.
- Per point/chain summaries: post-burn mean/SD/SEM (SEM via ESS), integrated
  autocorrelation time tau_int = 1/2 + sum_{t>=1} rho_t (truncated at first
  non-positive pair sum, Geyer-style) and ESS = n/(2 tau_int) for action density
  and ordering fraction; acceptance rate (overall and by move type); snapshot-panel
  means (full observable panel on snapshots).
- Per point pooled diagnostics: independent-seed agreement (difference of chain
  means, z-score using ESS-based SEs), hysteresis = chain-mean difference
  (antichain-init minus chain-init), bimodality coefficient
  BC = (skewness^2+1)/kurtosis of pooled post-burn action density (BC>0.555 flagged
  only as a hint, with histogram data saved), finite-size drift across N.
  No feature is labelled a phase transition from a single observable.
- Parallel tempering: **not** implemented in this pilot. Justification: the pilot's
  purpose is pipeline validation plus a first map; extreme-initialization comparison
  is the preregistered metastability diagnostic. If hysteresis/bimodality is large,
  equilibration is reported as a limitation and PT is the stated next step, not
  retrofitted post hoc to rescue a claim.
- Stopping rule: fixed proposal counts above; no adaptive extension based on results.

## 5. Experiment D — one-step RG thinning

Candidate-retention rule (fixed before scan): retain beta points at N=256 where
both chains satisfy: d_MM (snapshot mean) in [1.5,6], ordering fraction in
[0.02,0.6], |z| < 3 seed agreement for ordering fraction, acceptance > 0.01,
ESS(action density) > 50. If no beta is retained, that is reported, and a
clearly-labelled *diagnostic* RG displacement is still computed at
beta in {0.0,0.2,0.4,0.6,0.8}, N=256, to test the pipeline.
Thinning: retain each element independently with p=1/2, induced order; 4 independent
thinnings per snapshot, snapshots = retained post-burn snapshots of both chains.
Report before/after panel means and Delta_RG = after - before per observable with
SE across snapshot-thinning replicates (snapshots within a chain may be correlated;
SE is therefore optimistic and flagged).
Coupling projection Pi (precise, crude): beta_eff = grid beta minimizing
|f_scan(beta; N=128) - f_after|, using pooled scan ordering fractions at N=128
(the thinned size); Delta_beta = beta_eff - beta. If f_scan(beta) is non-monotonic,
Pi is many-to-one and Delta_beta is reported as ill-defined/ambiguous rather than
interpreted. A single thinning step is not fixed-point evidence.

## 6. Experiment E — second blocking map

Rank-stratified systematic blocking (fixed before comparison): order elements by
(height rank, seeded random tiebreak), retain every second element (indices
0,2,4,...; exactly ceil(N/2) retained), induced order. 4 random-tiebreak replicates
per snapshot, same snapshots as D. Compare normalized displacement vectors:
for each observable, delta / (SD of before-panel across snapshots + 1e-12), and the
Euclidean norm over the main panel (f, d_MM, m1, h/w, H). Disagreement between maps
is reported as a result.

## 7. Tests (must pass before production runs)

MM f(2)=0.5, f(4)=0.1 and inversion round-trip; sprinkling transitivity;
layered ordering fraction vs closed form; interval counts and BDG action on
chain/antichain/layered vs hand computation; thinning induced order is a subposet;
brute-force detailed balance of the add/remove-cover kernel on all naturally labeled
posets at N=4 for beta in {0, 0.4}; C self-test action values on chain/antichain/
layered. Test output saved to data/tests.txt.

## 8. Addendum (before production Experiment C, after smoke tests only)

Smoke runs (N=256, 20000 proposals, beta=0 and 0.4, not part of the scan) showed
(a) C implementation speed allows a larger pilot, and (b) mixing from the chain
initialization at beta=0 is slow (ordering fraction still ~0.99 after 20000
proposals). Proposal counts are therefore increased x5 relative to section 4:
300000 proposals/chain for N<=128, 200000 for N in {192,256}; burn-in remains 25%;
scalar recording every 500 proposals; snapshots every 20000 proposals after burn-in
for N>=192. Grid, seeds/initializations, candidate rule, and all definitions are
unchanged. This is recorded as a deviation from the appendix-scale defaults in
README/report. No scan results were inspected before this change.
