> **WITHDRAWN (2026-12-22 kernel correction):** this report predates the
> corrected addable kernel; its dynamical/PT numbers are withdrawn.
> Use `paper-ijmpa-revised-v2/`, `fix-run/`, and `revised-run/` instead.

# Parallel Tempering Follow-up Report

Run date: 2026-12-13. Master seed 20261213. The model, move set, and observable definitions are identical to the original benchmark (`../protocol.md` §1/§4): naturally labeled posets, 2D BDG S=N−2N1+4N2−2N3, weight exp(+βS), and add-relation (transitive closure)/remove-cover-relation moves with the proposal-count Hastings correction. This run performed computation only; the paper was not modified and the original `data/` were not overwritten.

**Conclusion in one sentence**: Parallel tempering did not bring β≥0.3 to equilibrium — under PT the two extreme initializations still flow to two different metastable branches (empty initialization → crystalline-like high-action branch, chain initialization → near-total-order branch), with maximum |Δf| of 0.52, the same order of magnitude as the original single chains, and ESS still in single digits. PT nevertheless provides new information absent from the original scan: (i) at β≤0.1 the two branches agree strictly and match the original single chains, independently validating the correctness of the pipeline; (ii) a steep transition exists near β≈0.14–0.16, beyond which there is a hysteresis loop rather than a reversible equilibrium curve; (iii) branch thermodynamic integration shows that the free energy of the crystalline branch is far below that of the near-total-order branch (ΔlogZ/N at β=0.8 is +4.8…+19.5, growing with N), i.e. the chain-initialization branch is very likely metastable with negligible equilibrium weight — but equilibration within the crystalline branch has not been demonstrated either (low ESS, action still drifting slowly), so **the original conclusion is unchanged and strengthened**: no β point passes the candidate-retention rule, there is no evidence for a continuum-limit/RG candidate point, and it can now be said more strongly that conventional PT with this move set is insufficient to equilibrate the system, with a barrier of the magnitude of a first-order-like nucleation barrier.

## 1. Methods

### 1.1 PT implementation (`code/pt.c`)

- The replica-slot β values are fixed and configurations are swapped between slots; adjacent pairs attempt swaps in alternating odd/even fashion, with acceptance rate min(1, exp((β_i−β_{i+1})(S_{i+1}−S_i))), satisfying detailed balance for the product measure ∏_i exp(β_i S(C_i)).
- The within-replica moves are line-for-line identical to the original `../code/mcmc.c` (same RNG, same Hastings correction); the observable panel reuses the original `causal.py` (copied unchanged to `code/causal.py`).
- Walker labels move with the configurations, recording one-way traversals (bottom↔top) and round trips; swap acceptance rates are recorded pair by pair (including a post-burn-in definition).

### 1.2 Smoke tests and ladder design (why the ladder is this dense)

1. Coarse ladder (Δβ=0.025–0.05, refined over β=0.1–0.3) smoke test: at N=128 many pairs had swap rates ≈0 (e.g. β=0.35↔0.40 gave 0.000), and at N=256 large areas were ≈0. The action jumps by ΔS~O(10²–10³) at the structural transition, so the coarse-ladder distributions do not overlap.
2. Dense ladder Δβ=0.01 (81 replicas) smoke test (N=64): post-burn swap rates had minimum 0.20–0.26 and median ~0.8, reaching the target range; but the two initializations still disagreed (see §2).
3. Swap-frequency smoke test: with swap-every=10, empty-initialization labels traversed 0 times (400k proposals/replica); with swap-every=1, they traversed 30 times (200k). The production runs used swap-every=2 (one swap round per 2 proposals per replica).
4. Correctness check: PT agrees with the original single chains in the equilibrated region. At N=64, β=0: PT f=0.970, S/N=0.51–0.53; original single chains f=0.969, S/N=0.54–0.58; at β=0.1: PT f=0.971, S/N=1.63–1.67; original single chains f=0.971, S/N=1.62–1.66. The β=0/0.1 comparisons for each N are in `data/pt_vs_original.csv` and all agree.
5. The code optimization (bitset active-word count Wact=ceil(N/64)) was verified by a same-seed line-by-line diff to produce output identical to that before optimization.

### 1.3 Production run scale

For each N, one PT chain for each of the two initializations (all replicas empty order / all replicas total order); burn-in 25%; scalars recorded every 500 proposals (as in the original Experiment C); snapshots saved at β∈{0,0.1,…,0.8} every 20000 proposals (after burn-in).

| N | Δβ | Replicas | proposals/replica | burn-in | Wall clock (empty/chain) | Traversals (empty/chain) | Round trips (empty/chain) |
|---|---|---|---|---|---|---|---|
| 64 | 0.01 | 81 | 300000 | 75000 | 740s / 607s | 7 / 69 | 0 / 18 |
| 96 | 0.01 | 81 | 200000 | 50000 | 1124s / 920s | 16 / 52 | 0 / 14 |
| 128 | 0.01 | 81 | 150000 | 37500 | 1451s / 1193s | 16 / 31 | 0 / 1 |
| 192 | 0.02 | 41 | 80000 | 20000 | 1015s / 610s | 20 / 15 | 3 / 2 |
| 256 | 0.02 | 41 | 60000 | 15000 | 807s / 442s | 21 / 15 | 3 / 3 |

Total wall clock 2541s (4 processes in parallel, sharing approximately 1.5 CPU cores). Trade-off note: for N≥192, because the cost per proposal scales as ~N² and swap rates fall with N, the ladder was relaxed to Δβ=0.02 and the number of steps reduced — this is a computational trade-off, the large-N results are of lower quality than those at N≤128, this is noted faithfully in the report, and no extrapolation is made. The individual seeds are in `data/pt_configs.json`.

## 2. Core question (a): Is the system equilibrated after PT? — Yes at β≤0.1, no at β≥0.3

Dual-initialization ordering-fraction differences |Δf| (β grid 0.0–0.8):

| N | β=0 | 0.1 | 0.2 | 0.3 | 0.4 | 0.5 | 0.6 | 0.7 | 0.8 |
|---|---|---|---|---|---|---|---|---|---|
| 64 | 0.001 | 0.001 | 0.010 | 0.044 | 0.123 | 0.187 | 0.234 | 0.234 | 0.361 |
| 96 | 0.000 | 0.000 | 0.008 | 0.118 | 0.177 | 0.284 | 0.313 | 0.285 | 0.328 |
| 128 | 0.000 | 0.000 | 0.010 | 0.123 | 0.265 | 0.305 | 0.330 | 0.360 | 0.372 |
| 192 | 0.000 | 0.000 | 0.006 | 0.219 | 0.315 | 0.439 | 0.439 | 0.441 | 0.425 |
| 256 | 0.000 | 0.000 | 0.014 | 0.223 | 0.372 | 0.407 | 0.505 | 0.509 | 0.524 |

- **β≤0.1**: The two initializations agree (|Δf|≤0.001), ESS(f) is 43–450, and the results match the original single chains. Equilibrated, with typical configurations still near-total orders (f=0.97–0.99, d_MM≈1.01–1.05).
- **β=0.2**: |Δf|≈0.006–0.014, superficially close, but ESS(f) is only 8–14 and ESS(S) 4–7, and the two branches' S/N already differ by 2.7–6.6 (e.g. at N=256: 13.5 vs 6.9). This is the front of the transition region, not demonstrated equilibrium.
- **β≥0.3**: The two branches are completely separated, |Δf| grows with β and N to a maximum of 0.52 (N=256, β=0.8), the same as the original single chains' maximum seed difference of 0.52. The median ESS(S) is ~3 (single digits, the same order of magnitude as the original scan's median ESS of 4.4 at β≥0.2). **Not equilibrated.**
- **Swap rates are not the bottleneck (N≤128)**: Post-burn swap rates have median 0.73–0.91 and minimum 0.05–0.33, with most pairs above the 0.2–0.5 target; yet empty-initialization round trips number 0 (N≤128) and the labels are segregated by phase — crystalline configurations descending to low β do not melt and return, and near-total-order configurations ascending to high β do not nucleate. A high swap acceptance rate ≠ phase mixing; this is the methodological lesson from this run most worth putting in the paper. At N≥192 (Δβ=0.02) the median swap rate falls to 0.27 (empty initialization) with minimum 0.000, so the ladder itself is also not dense enough.
- Within-branch drift: comparing the first and second post-burn halves, the empty branch's S/N at β=0.8 is still drifting upward (e.g. N=256: 46.8→52.9; N=128: 37.3→38.5), and the chain branch's S/N also drifts slowly upward. Both branches are merely metastable plateaus, not within-branch equilibrium.

Figures: `figures/figPT_beta_scan.png` (dual-initialization β scan), `figures/figPT_swap_rates.png` (swap rates), `figures/figPT_agreement.png` (|Δf| vs β).

## 3. Core question (b): Observables of the two branches and the phase structure

All of the following are branch descriptions (not equilibrium-ensemble means), at β grid points; the full table is in `data/pt_summary_by_init.csv`.

**Empty initialization (crystalline branch)** f / S/N / d_MM (inverted from the mean f):

| N | β=0.2 | β=0.5 | β=0.8 |
|---|---|---|---|
| 64 | 0.941 / 13.5 / 1.10 | 0.763 / 20.1 / 1.41 | 0.585 / 29.3 / 1.79 |
| 128 | 0.969 / 14.1 / 1.05 | 0.674 / 32.6 / 1.59 | 0.605 / 37.9 / 1.74 |
| 256 | 0.976 / 13.5 / 1.04 | 0.584 / 43.8 / 1.79 | 0.466 / 49.9 / 2.09 |

**Chain initialization (near-total-order branch)**: For all N at β≥0.2, f=0.95–0.99, d_MM=1.01–1.09, S/N=6.9–13.3, with large height h (h≈109 at N=256, β=0.8); i.e. the PT annealing cycles did not make it crystallize either.

Snapshot panel (β=0.8, empty branch): d_int=2.5–3.5, systematically above d_MM (1.7–2.1), so the two dimension estimators contradict each other (as in the original scan); C_NL≈−0.30…−0.34 (sprinkling calibration ~0), H=0.12–0.23, height h≈9–11, rank width 19–49. That is, the crystalline branch consists of layered-like, inhomogeneous, nonlocal configurations, not a continuum-like ensemble. Chain-branch snapshots give d_int≈1.03–1.18, C_NL≈−0.01…−0.05, H≈0.

**Phase-transition signal**: Both branches' S/N(β) rise steeply at β≈0.14–0.16 (the transition front) and then bifurcate into a hysteresis loop; the empty branch's f(β) descends with β in multiple steps (a sequence of structural transitions), not a single smooth crossover. The hysteresis loop + nucleation failure + ΔlogZ growing with N (next section) jointly point to a first-order-like picture, but **under unequilibrated conditions no claim can be made to have measured the order of the transition or a precise critical β**; the transition-front location β≈0.14–0.16 is only the branch bifurcation point.

### Branch free energies (thermodynamic integration, new analysis)

dlogZ/dβ=⟨S⟩_β. The two branches coincide at β≤0.1, so ΔlogZ(β)=∫₀^β(⟨S⟩_empty−⟨S⟩_chain)dβ′ estimates the log weight ratio of the two branches (`data/pt_branch_TI.csv`):

| N | β=0.2 | 0.3 | 0.5 | 0.8 |
|---|---|---|---|---|
| 64 | +0.15 | +0.46 | +1.79 | +4.82 |
| 128 | +0.21 | +1.27 | +5.20 | +12.37 |
| 256 | +0.22 | +1.90 | +8.30 | +19.54 |

(The table gives ΔlogZ/N.) That is, at β≥0.3 the crystalline branch's free energy is far below that of the near-total-order branch, with the difference growing approximately linearly in N — if the branch TI approximation holds, the equilibrium ensemble is dominated by the crystalline branch and the chain branch's weight ~exp(−N·Δ) is negligible. **Caveat**: TI assumes each branch is internally equilibrated and that the branch definition is continuous along β; in reality both branches drift slowly, so ΔlogZ is an order-of-magnitude estimate rather than a precise free energy. But the sign and magnitude (5–20 natural-log units per element at β=0.8) can hardly be overturned by drift corrections. In other words: the original scan's "chain initialization trapped in a near-total order" is in all likelihood a metastable trap rather than an equilibrium phase; but the crystalline branch's precise equilibrium observables have still not been measured accurately.

## 4. Core question (c): Comparison with the original single chains — conclusion unchanged, some values revised

- **Confirmed**: equilibrium and near-total order at β≤0.1; metastability and dual branches at β≥0.2; no β point passes the original candidate-retention rule (at N=256 and β≥0.5 the empty branch's f and d_MM enter the window, but the chain branch has f≈0.99, the seed z is enormous, and ESS is in single digits, so the rule still fails everywhere); d_MM and d_int contradict each other; C_NL is far from 0. The continuum-limit/RG candidate conclusion is unchanged.
- **Revised/refined**:
  1. The transition front is located at β≈0.14–0.16 (the original scan grid could only place it near β≈0.2).
  2. PT annealing brings both branches to "deeper" metastable states than the original single chains: e.g. at N=64, β=0.8 the empty branch has S/N=29.3 (original single chain 21.0) and the chain branch S/N=13.3 (original single chain 6.6); at N=256, β=0.8 the empty branch has f=0.466 (original 0.484) and S/N=49.9 (original 54.1, with fewer PT steps and still drifting upward). The original single chains' branch values are not branch equilibrium values, and this is now clearer.
  3. The original report's judgment that "PT is the essential next step" needs revision: **conventional β-PT with this move set is not enough**. Swap rates meeting their target and labels able to traverse (chain-initialization round trips up to 18) still cannot nucleate/melt; the barrier lies in configuration space, not in the β ladder.
- **New phenomena**: The hysteresis loop widens with N (maximum |Δf| 0.36→0.52, N=64→256); ΔlogZ/N grows with N; the empty branch shows multi-step structural transitions. All of this is compatible with a first-order-like crystallization picture and incompatible with a "smooth crossover to a continuum-like phase" picture — but it remains metastable-branch evidence, not an equilibrium phase diagram.

## 5. Limitations and next steps

1. Non-equilibration (β≥0.3) is the central fact of this report; no branch mean should be written up as an equilibrium result. Single-digit ESS means the branch means themselves carry large errors/drift.
2. At N≥192 the ladder Δβ=0.02 is not dense enough (minimum swap rate 0.000) and the number of steps is also smaller; the large-N branch values are of the poorest quality and serve only as trend references.
3. The measure (natural-labeling multiplicity) and the BDG dimension/sign choices are the same as in the original pilot and were not resolved in this round; the conclusion that the crystalline branch dominates depends on these choices.
4. Genuine equilibration next would require methods that cross the nucleation barrier, not a denser β ladder:
   - umbrella sampling / Wang–Landau on an order parameter (S, f, or height), measuring P(S) and the two-phase free-energy difference directly;
   - nonlocal moves (e.g. layered-reorganization proposals) with a proof of Hastings correctness;
   - or accepting the metastable-branch physics and rewriting the paper's claim as "crystalline-branch dominance + nucleation-barrier quantification," using branch TI in place of an equilibrium scan.
   Until then, for submission the PT results should be written up as the honest negative result "enhanced sampling still does not equilibrate; barrier quantification," not as equilibrium evidence.

## 6. File inventory

- Code: `code/pt.c`, `code/run_pt.py`, `code/analyze_pt.py`, `code/causal.py` (copied unchanged)
- Raw data: `data/series/*.csv` (scalar series for the 10 PT chains), `data/swaps/*.csv` (pair-by-pair swap statistics), `data/snapshots/*.snap`
- Analysis tables: `data/pt_summary_by_init.csv`, `data/pt_agreement.csv`, `data/pt_snapshot_panel.csv`, `data/pt_swap_summary.csv`, `data/pt_vs_original.csv`, `data/pt_branch_TI.csv`, `data/pt_configs.json`, `data/pt_run_log.json`
- Figures: `figures/figPT_beta_scan.png`, `figures/figPT_swap_rates.png`, `figures/figPT_agreement.png`
