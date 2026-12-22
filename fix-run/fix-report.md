# Irreversibility of the MCMC Move Set: Reproduction, Correction, and Impact Assessment

Date: 2026-12-22. Directory `fix-run/` (newly created; old data not overwritten).
Code: `code/exact.py` (enumeration + sparse transition matrix), `code/fix.c` (C implementation, `--mode orig|reject|addable`, including `--wl`).
Data in this repository: `data/exact.json`, `data/exact.log`, `data/key_summary.csv`, `data/key.log`, `data/wl_*.log`. (Large per-chain series CSVs, e.g. `small_N7_*.csv` and `key_*.csv`, are retained in the project archive, not this repository.)

**One-sentence conclusion**: The original kernel (closure add + cover deletion, with Hastings count ratio A/L′) does not satisfy detailed balance, and its stationary distribution is strongly biased toward near-total orders; both corrected versions strictly satisfy detailed balance and are connected, and the single-relation addable version is recommended.
The original qualitative dynamical conclusions (equilibrated near-total order for β≤0.1, transition front at 0.14–0.16, two-branch metastability for β≥0.3)
**cannot stand as stated** under the corrected version: typical corrected configurations at β=0 have f≈0.25 rather than 0.97,
the S distribution is shifted far to the left overall, and the two initializations are far from converged within 300k proposals. The paper must be corrected.

---

## 1. Proof of the Problem

### 1.1 Irreversibility counterexample (rigorous)

N=4, state X = {0<1, 2<3}; add the incomparable pair (1,2) and take the transitive closure:
A = past(1)∪{1} = {0,1}, B = future(2)∪{2} = {2,3},
adding 4 relations in total, {1<2, 1<3, 0<2, 0<3}, to obtain Y.
The reverse operation can delete only one cover, removing at most 1 relation,
so **no single-step reverse move can return to X**: q(Y→X)=0 while q(X→Y)>0.
(Note: an add whose closure adds only 1 relation is reversible; e.g., for N=3, {0<1,0<2} with add (1,2)
adds only 1<2, and deleting it returns to the original state; irreversibility holds if and only if the closure adds ≥2 relations.)
The original Hastings count ratio A/L′ assigns a positive acceptance rate to such proposals, so
π(X)P(X→Y) > 0 = π(Y)P(Y→X), violating detailed balance. ∎

General criterion: an add is irreversible ⟺ the transitive closure adds ≥2 relations. Cover deletion is always reversible
(after deleting i<j and re-adding (i,j), the closure restores exactly that one relation: the relations between elements of past(i) and j,
and between i and elements of future(j), are present both before and after the deletion).

### 1.2 Root cause of the paper/test inconsistency (source check)

- Paper (IJMPA manuscript `main-ijmpa.tex`, §Measure and moves, Eq. hastings):
  acceptance rates a_add = min(1, e^{βΔS}·A/L′), a_remove = min(1, e^{βΔS}·L/A′);
  it also states that "Detailed balance and connectivity were verified by brute force over all
  40 naturally labeled posets at N=4 for β=0 and 0.4, with maximum
  detailed-balance error of order 10^{-16}".
- The brute-force verification in `code/tests.py` does **not** use this acceptance rate: it computes the actual reverse proposal probability
  qr = Σ q(Rn→R), with acceptance rate min(1, e^{βΔS}·qr/qf). Irreversible adds have qr=0 and
  are automatically rejected — i.e., the test verifies the reject corrected version described below, so the ~1e-16 error is genuine,
  but the kernel tested is not the same as the C code `code/mcmc.c` (count ratio A/L′) or the equation in the paper.
- `report.md` §1 and `protocol.md` likewise repeat the claim that "detailed balance at N=4 has been verified".
- Nyx's independent enumeration at N=4: the literal version has maximum detailed-balance error 0.167 at β=0 and 0.83 at β=0.4
  (under its normalization convention; §2 of this report uses a π-normalized convention, and the order-of-magnitude conclusion agrees: the error is nonzero and large).

### 1.3 Note on cross-checking the Nk convention

Paper: N_k = number of intervals with exactly k−1 interior elements, N_1 = links,
S = N − 2N_1 + 4N_2 − 2N_3. Code `mcmc.c`: Nk[cnt], cnt = number of interior elements,
S = N − 2Nk[0] + 4Nk[1] − 2Nk[2]. The two agree.
Nyx's early probe ⟨S⟩=5.2826 (N=7, β=0, exact) corresponds to the shifted formula
N − 2N_{interior 1} + 4N_{interior 2} − 2N_{interior 3} (enumeration in this report recomputes the mean of that shifted formula
as exactly 5.282574), and its ⟨f⟩=0.423 agrees with this report. Nyx has corrected the convention;
after correction, the single-relation version at N=7, β=0 gives ⟨S⟩=−0.090, matching this report's exact value −0.090036.

---

## 2. Independent Reproduction: Exact Enumeration at Small N

Full enumeration of naturally labeled posets (96,428 at N=7), power iteration on the sparse transition matrix to obtain the stationary distribution,
compared against the target π ∝ exp(βS) (`data/exact.log`):

| N | β | Exact ⟨S⟩ | Exact ⟨f⟩ | Original stationary ⟨S⟩ | Original ⟨f⟩ | Δ⟨S⟩ | Δ⟨f⟩ | Fraction of irreversible adds |
|---|---|---|---|---|---|---|---|---|
| 3 | 0 | 1.000 | 0.476 | 1.067 | 0.570 | +0.067 | +0.094 | 0.182 |
| 5 | 0 | 0.692 | 0.444 | 2.098 | 0.679 | +1.406 | +0.235 | 0.367 |
| 6 | 0 | 0.365 | 0.433 | 2.793 | 0.719 | +2.429 | +0.287 | 0.422 |
| 7 | 0 | −0.090 | 0.423 | 3.464 | 0.752 | +3.554 | +0.329 | 0.464 |
| 7 | 0.3 | 9.437 | 0.507 | 21.049 | 0.746 | +11.613 | +0.239 | 0.464 |

The L1 distance between the original stationary distribution and the target at N=7, β=0 is 1.62 (maximum 2),
and the detailed-balance residual is max|π_iP_ij − π_jP_ji| = 8.6e-7 (π-normalized, with single-element probabilities of order ~1e-5,
so the relative error is of order ~10%, not numerical noise). Long-chain reproduction (N=7, 5M proposals):
the original version at β=0 gives ⟨S⟩=3.464±0.034, ⟨f⟩=0.7520, agreeing with the analytic stationary values 3.464/0.752,
and differing from the exact values −0.090/0.423 by about 100σ (S) — the bias is confirmed, in the direction of a **systematic bias toward high f and high S**.

Note: the irreversible fraction grows with N (at N=7, 46% of add proposals are already irreversible, averaged over the state space),
of the same order as the ~30% at N=64 reported by Nyx (measured on-chain, under that convention).

---

## 3. The Two Corrected Versions

### 3.1 Definitions and equivalence

- **Reject version**: proposals as in the original version (uniform choice of an incomparable pair, closure add; uniform choice of a cover to delete),
  but adds whose closure adds ≥2 relations are rejected outright (self-loop); the Hastings count ratio is unchanged
  (add: A/L′, remove: L/A′).
- **Addable version (single-relation)**: adds are chosen uniformly only among addable pairs — incomparable pairs (i,j) satisfying
  past(i)⊆past(j) and future(j)⊆future(i) (equivalently, adding the single relation i<j remains transitive);
  cover deletion is unchanged. Hastings: adds use na/L′ (na = number of addable pairs), removals use L/na′.

**Key fact**: the closure adds exactly 1 relation ⟺ the pair is addable. Hence the **transition edge sets of the two versions are identical**
(pairs of posets differing by one relation); they differ only in the proposal distribution: the reject version wastes proposal probability
on irreversible pairs (self-loops), while the addable version proposes only reversible pairs. Nyx's report that "the restricted-closure version's state graph is disconnected"
uses a different restricted definition; the reject version defined in this report has the same graph as the addable version, and its connectivity is shown below.

### 3.2 Verification of detailed balance and connectivity

Enumerating the transition matrix (N=3,5,6,7; β=0,0.3), both versions give:
max|π_iP_ij − π_jP_ji| ≤ 4.1e-20 (all directed pairs; row sums and support symmetry asserted, stationary power iteration asserts convergence), L1 distance between the stationary distribution and the target ≤ 7e-11 (within power-iteration tolerance),
and ⟨S⟩/⟨f⟩ agreeing with the exact values digit by digit. Long chains at N=7 with 5M proposals:
reject at β=0 gives ⟨S⟩=−0.074±0.025, addable −0.059±0.024 (exact −0.090);
at β=0.3 both versions give 9.43±0.05 (exact 9.437). ✓

Connectivity: any poset can reach the empty poset by deleting covers one at a time (cover deletion preserves transitivity),
so the edge set is connected; `code/exact.py` BFS on the undirected support graphs at N=3,5,6,7 confirms a single connected component (all states reached from state 0) for both corrected versions. ✓
Aperiodicity: the antichain/chain has an empty move class, hence a 1/2 self-loop, in the connected class. Both versions are ergodic, with unique stationary distribution given by the normalization of exp(βS).

### 3.3 Efficiency comparison (N=64, 300k proposals)

| β | init | Reject acceptance rate | Addable acceptance rate |
|---|---|---|---|
| 0 | empty/chain | 0.32/0.39 | 0.97/0.97 |
| 0.1 | empty/chain | 0.25/0.29 | 0.81/0.81 |
| 0.3 | empty/chain | 0.15/0.09 | 0.30/0.07 |

At low β the addable version's acceptance rate is about 3 times that of the reject version (no wasted proposals),
and each step requires only computing the addable set (the same order of cost as the incomp set).
Relation to the literature: standard MCMC for 2d orders uses permutation-swap moves (Surya et al.),
whose state space is 2d orders rather than all naturally labeled posets, so it cannot be transplanted directly;
single-relation add/remove-cover is the natural correction on this state space, with the same edge set as the
kernel actually verified in tests.py. **The addable version is recommended as the primary kernel**, with the reject version as an independent-implementation cross-check
(the two have the same edge set but different proposal distributions, so their stationary distributions must agree — an excellent mutual check).

### 3.4 WL flatness measurements (as observed)

N=64, empty initialization, bin width 32, ln f0=1, flatness criterion 80% (visited bins), cap of 5M proposals:
the original version with wide window [−256,1408), the addable version with wide window, and the addable version with left-shifted window [−1408,384) **all achieved 0 rounds of flatness**.
A single wide window is infeasible (consistent with Nyx's narrow-window/split-window convergence probes: windows must be split, with widths ~256–640 and overlapping stitching).
The corrected S distribution is shifted far to the left (typical S≈−934 at β=0, N=64), so windows must be re-set with an overall leftward shift,
and seeding high-S windows with initial configurations is a known risk (Nyx's three-window probe has converged: low/mid/high windows at
7.98M/11.45M/25.05M proposals, with 82/80/56 round trips; given for reference, its stitching not independently reproduced).

---

## 4. Reruns at Key Points: Original vs. Addable Version

Conditions identical to the original paper's scan: 300k proposals, averaging after 25% burn-in, recording interval 500,
seed 20261222. The original version at β=0.15 was rerun for this report; the remaining original-version data are taken from the existing `data/c_series/`.
**Warning**: the corrected single-relation moves mix much more slowly, and the two initializations generally have not converged within 300k
(see the quartile drift, `data/key_*.csv`); the corrected-version numbers in the tables below are **same-condition comparisons**,
not equilibrium values, and must not be cited as equilibrium results.

N=64 (S/N, f, acceptance rate):

| β | init | Original S/N | Original f | Corrected S/N | Corrected f | Corrected acceptance rate |
|---|---|---|---|---|---|---|
| 0 | empty | 0.575 | 0.969 | −14.26 | 0.246 | 0.97 |
| 0 | chain | 0.543 | 0.969 | −14.63 | 0.375 | 0.97 |
| 0.1 | empty | 1.616 | 0.971 | −0.78 | 0.313 | 0.81 |
| 0.1 | chain | 1.659 | 0.971 | −2.18 | 0.313 | 0.81 |
| 0.15 | empty | 7.643 | 0.955 | 8.14 | 0.306 | 0.66 |
| 0.15 | chain | 9.030 | 0.951 | 19.45 | 0.585 | 0.60 |
| 0.3 | empty | 20.290 | 0.887 | 27.11 | 0.382 | 0.30 |
| 0.3 | chain | 9.226 | 0.961 | 18.34 | 0.848 | 0.07 |
| 0.8 | empty | 20.972 | 0.625 | 17.63 | 0.338 | 0.08 |
| 0.8 | chain | 6.642 | 0.971 | 7.82 | 0.960 | 0.001 |

N=128:

| β | init | Original S/N | Original f | Corrected S/N | Corrected f | Corrected acceptance rate |
|---|---|---|---|---|---|---|
| 0 | empty | 0.595 | 0.984 | −27.23 | 0.223 | 0.98 |
| 0 | chain | 0.562 | 0.985 | −23.25 | 0.553 | 0.98 |
| 0.1 | empty | 1.683 | 0.986 | −10.65 | 0.219 | 0.93 |
| 0.1 | chain | 1.651 | 0.986 | −1.72 | 0.406 | 0.78 |
| 0.15 | empty | 13.637 | 0.969 | −4.73 | 0.229 | 0.88 |
| 0.15 | chain | 13.729 | 0.970 | 16.18 | 0.700 | 0.62 |
| 0.3 | empty | 30.539 | 0.823 | −5.29 | 0.193 | 0.85 |
| 0.3 | chain | 10.680 | 0.976 | 16.56 | 0.924 | 0.11 |
| 0.8 | empty | 34.731 | 0.577 | 11.74 | 0.219 | 0.42 |
| 0.8 | chain | 6.467 | 0.987 | 6.64 | 0.984 | 0.003 |

How to read this:
- **β=0**: the original version's f≈0.97–0.99 "near-total order" is a product of kernel bias.
  The corrected version gives f≈0.22–0.55 (the two initializations have not converged; at N=64, S/N is already close, at −14.3/−14.6,
  while f still differs, 0.25 vs. 0.38). Under the uniform naturally labeled measure, typical configurations are far from near-total orders.
  The paper's narrative that "the β=0 baseline is dominated by labeling multiplicity, with f≈0.99" needs rewriting:
  the labeling-multiplicity argument itself is not wrong, but the numerical value f≈0.99 is.
- **β=0.1**: the original version's "equilibrated" appearance (agreement between the two initializations) is the bias pushing both chains to the same wrong distribution;
  in the corrected version, the two initializations differ in S/N by 1.4 (N=64) to 8.9 (N=128) and are not equilibrated.
  The conclusion that "β≤0.1 is equilibrated" **does not hold** (at least, it is unproven at this number of proposals and with this move set).
- **β=0.15–0.3**: in the corrected version the gap between the two initializations is large and still drifting
  (e.g., at N=128, β=0.3, the empty initialization's S/N quartiles drift continuously upward, −12.4→−1.8,
  while the chain initialization goes 11.9→18.4); metastability/slow mixing qualitatively persists,
  but the transition location and the branch values of S/N and f all change, and there is **no basis for retaining the "front at 0.14–0.16"**;
  it must be remeasured with corrected-version WL/PT.
- **β=0.8 chain**: both versions freeze in a near-total order (acceptance rate ~0.001); the "frozen" character of this branch
  is qualitatively consistent, but this is only a metastable trap of the chain initialization and does not constitute an equilibrium conclusion.

---

## 5. Impact Grading for Each Conclusion of the Paper

**Unaffected**:
- Sprinkling calibration (Myrheim–Meyer dimension recovery), layered negative controls, definitions of the observable panel and
  relabeling invariance, the protocol/pre-registration framework itself, and thinning/blocking map *definitions* (protocol only).
- The Experiments D/E displacements were measured on withdrawn-kernel snapshots, were not rerun, and are **withdrawn**
  in full, as is the four-dimensional-action check; no RG-displacement or dimension-of-action claim stands.
- "No candidate is retained" holds only by default: the candidate rule (defined at N=256) was not formally evaluated
  and N=256 was not rerun, so this is not evidence for or against a continuum candidate.

**Order-of-magnitude/numerical corrections (conclusion framework retainable, all numbers replaced)**:
- All dynamical scan numbers (tables and figures of S/N, f, and d_MM versus β/N).
- The β=0 baseline narrative (f≈0.99 → f of order ≈0.25, with S/N strongly negative).
- PT swap acceptance rates, branch thermodynamic-integration ΔlogZ, and barrier estimates (the PT swap step itself
  has no detailed-balance problem, but each single-β chain kernel is wrong, so the product measure is not the target measure).
- All WL stage 0/1 results (same kernel; stage 1 "validation passed" is only self-consistency of the wrong distribution).

**Possibly overturned (must be remeasured before being claimed again)**:
- "β≤0.1 is equilibrated."
- "Transition front at β≈0.14–0.16" and the equal-depth bimodality at β_c≈0.14–0.15.
- The branch-weight judgment that "the crystalline branch has much lower free energy and the chain branch is metastable" (direction unknown; must be recomputed).
- The paper's Eq. hastings and the statement of an "N=4 detailed-balance error of 1e-16" (inconsistent with the implementation; must be corrected).

---

## 6. Draft Points for a Correction/Supplement to IJMPA

1. **Proactively and early**, contact the editor to explain that a kernel implementation error has been found (do not wait for a referee to catch it):
   state the nature of the error in one sentence (closure adds are irreversible and the count-ratio Hastings factor does not hold),
   its scope of impact (all dynamical numbers, including D/E and the 4D check), and the unaffected parts (calibration/protocol definitions only).
2. Attach the corrected kernel definition (addable single-relation + Hastings na/L′) and
   the small-N enumeration verification (at N∈{3,5,6,7} the stationary distribution agrees digit by digit with exp(βS), plus connectivity).
3. Request replacement with a revised manuscript: rerun the dynamical scan (longer chains + a convergence criterion for the two initializations),
   and redo the transition location and branch weights with corrected-version PT/WL; if the editor does not accept replacement,
   then when withdrawing and resubmitting to EPJ Plus, redo everything in full with the corrected version and carry over none of the old numbers.
4. In the revised manuscript, state explicitly the consistency check between tests and the production kernel
   (brute-force verification at N=4 using the same kernel), to avoid repeating the mistake of "testing A while running B".
5. Be honest about timescales: the corrected version mixes slowly, and 300k proposals are not enough;
   equilibrium claims must be based on convergence of the two initializations plus ESS, and non-convergence should be reported as non-convergence.

---

## 7. Incomplete/Unverified (As Observed)

- Corrected-version equilibrium values have not been measured: the two initializations do not converge within 300k proposals,
  and this report gives no corrected-version equilibrium ⟨S⟩/⟨f⟩ numbers (except the small-N exact values).
- Split-window WL stitching has not been independently reproduced (only the negative result of 0 flatness for a single wide window, plus Nyx's probe for reference).
- Corrected-version PT has not been rerun; corrected values of ΔlogZ, the barrier, and β_c are unknown.
- N=96/192/256 have not been rerun (same kernel error, conclusions invalidated to the same degree; no need to reproduce each one).
