# Causal-set MCMC kernel — Lean 4 formalisation

Formal verification (Lean 4.15.0 + Mathlib v4.15.0) of the corrected
addable/remove-cover MCMC kernel for sampling finite causal sets with target
weight `π(R) ∝ exp (β * S R)`, as implemented in
`fix-run/code/fix.c` (`--mode addable`) and validated by
exact enumeration in `fix-run/code/exact.py`.

## Build

Toolchain: Lean 4.15.0 + Mathlib v4.15.0 (pinned in `lean-toolchain` /
`lakefile.lean`).  From the repository root:

```sh
cd lean-kernel && lake exe cache get && lake build
```

## Counting conventions (both formalised)

Two kernels are formalised.  The general kernel counts addable pairs as
ordered pairs `(i, j)` satisfying `Addable` with no label-order
restriction.  The naturally labelled kernel (`kernelNatP`, states
`NatPosetState N` on `Fin N` with `R i j → i < j`) counts addable/cover
pairs only for `i < j`, matching the production C implementation
(`fix-run/code/fix.c`) exactly in its Hastings counts `naCountNat` /
`coverCountNat`.  Dependencies are locked in `lake-manifest.json`
(Mathlib v4.15.0).

## Contents (`CausalSet/Kernel.lean`)

Definitions: `IsPoset`, `Addable` (incomparable, `past(i) ⊆ past(j)`,
`future(j) ⊆ future(i)`), `Cover`, `insertRel`, `removeRel`, move-graph
`Adj`/`Reach`.

Theorems:

- `insertRel_poset`, `removeRel_poset` — both moves preserve poset-ness.
- `remove_insert`, `insert_remove` — the moves are exact inverses.
- `addable_insert_cover` — after an add, the new pair is a cover.
- `cover_remove_addable` — after removing a cover, the pair is addable.
  (Structural reversibility — what the original closure-add kernel lacked.)
- `exists_cover` — a nonempty finite poset has a cover (minimal interval).
- `reachable_empty` — every finite poset reaches the empty poset by cover
  deletions (strong induction on the number of related pairs).
- `connected` — the move graph on finite posets is connected.
- `mh_detailed_balance` — abstract Metropolis–Hastings detailed balance.
- `add_remove_detailed_balance` — detailed balance for one add/remove pair
  with the implemented Hastings count ratio `na / L'` (resp. `L' / na`) and
  proposal probabilities `(1/2)/na`, `(1/2)/L'`.
- `stationary_of_detailed_balance` — detailed balance + row-stochastic
  implies `π` stationary.

Full transition kernel (`kernelP` on `PosetState α`, the finite posets):
fair coin between add/remove branches, uniform choice within a branch,
Hastings acceptance with counts bound to the actual finset cardinalities
`naCount`/`coverCount`, rejection self-loop mass `1 - acceptedMass` on the
diagonal, and the boundary cases `na = 0` / `L = 0` included (that branch
contributes no flow; its mass lands in the self-loop).

- `naCount_pos_of_addable`, `coverCount_pos_of_cover`,
  `naCount_eq_zero_iff`, `coverCount_eq_zero_iff` — count binding.
- `addFlow_eq_zero_of_naCount_eq_zero`,
  `removeFlow_eq_zero_of_coverCount_eq_zero` — empty-branch boundaries.
- `kernelP_nonneg`, `kernelP_row` — entrywise nonnegative, row-stochastic.
- `kernelP_self` — diagonal is exactly the rejection mass.
- `addFlow_detailed_balance`, `removeFlow_detailed_balance` — cross terms;
  contributing pairs are the same finset by structural reversibility.
- `kernelP_detailed_balance` — full-matrix detailed balance
  `π x * P x y = π y * P y x` for `π ∝ exp (β * S)`, arbitrary action `S`.
- `weight_stationary`, `targetDist_stationary`, `sum_targetDist` —
  stationarity instantiated, unnormalised and normalised.
- `kernelP_pos_of_adj` — every move-graph edge has positive probability;
  with `connected`, the kernel is irreducible on finite posets.
- `kernelP_self_ge_half_of_coverCount_eq_zero`,
  `kernelP_aperiodic_witness` — cover-free states (in particular the
  empty poset) have self-loop probability at least `1 / 2`: an
  aperiodicity witness for the irreducible chain.

Naturally labelled kernel (`kernelNatP` on `NatPosetState N`, `i < j`
counting as in the C code): `insertRel_nat`, `removeRel_nat`,
`naCountNat` / `coverCountNat` count binding,
`kernelNatP_nonneg`, `kernelNatP_row`, `kernelNatP_self`,
`addFlowNat_detailed_balance`, `removeFlowNat_detailed_balance`,
`kernelNatP_detailed_balance`, `weightNat_stationary`,
`targetDistNat_stationary`, `connected_nat`,
`kernelNatP_pos_of_adjNat`, `kernelNatP_aperiodic_witness`.

Executable kernel and refinement (`execKernelQ`): states are finite sets
of related pairs (`ExecState N = Finset (Fin N × Fin N)`); addable/cover
tests (`execAddableB`/`execCoverB`), move enumeration
(`execAddablePairs`/`execCoverPairs`), counts (`naExec`/`coverExec`),
validity checking (`execValidB`), successors (`insert`/`erase`,
`execStep`) and rational transition probabilities (`execKernelQ`,
`execAcceptedMassQ`) are computable definitions, parametrised by
acceptance oracles `accAdd accRem : Fin N × Fin N → ℚ` -- the real
exponential inside the Hastings acceptance is the only non-executable
ingredient, isolated as an oracle.  Refinement theorems:
`execAddablePairs_eq`/`execCoverPairs_eq`, `naExec_eq`/`coverExec_eq`,
`execRel_insert`/`execRel_erase`, `execValidB_iff`, `exec_repr_exists`,
validity preservation (`execValidB_insert_of_addable`,
`execValidB_erase_of_cover`), and the main entry-by-entry equivalence
`execKernelQ_cast_eq_kernelNatP`: when the oracles agree with the
abstract Hastings acceptances, the executable kernel coerced to `ℝ`
equals `kernelNatP`; hence `execKernelQ_detailed_balance`.  This does
not verify the production C code, its RNG, or floating-point `exp`.
Build-time `#eval` sanity checks are included (empty state at `N = 3`:
`naExec = 3`; a 3-chain: `coverExec = 2`; unit-oracle kernel entry
`1 / 6`).

No `sorry` (2496 lines, 122 theorems in `CausalSet/Kernel.lean`).
CI (`.github/workflows/lean.yml`) builds this formalisation and
enforces an axiom whitelist (propext/Classical.choice/Quot.sound)
on the main theorems. This formalisation is written up as part of
the merged Lean pipeline manuscript in `../paper-lean-pipeline/`
(submission package prepared, not yet submitted, no manuscript
number); it has not been submitted separately anywhere.
