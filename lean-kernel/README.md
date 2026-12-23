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

## Counting convention

The Lean formalisation counts addable pairs as ordered pairs `(i, j)`
satisfying `Addable` with no label-order restriction (the "no-direction"
version: direction is fixed by the addable condition itself, not by labels).
The C implementation (`fix-run/code/fix.c`) instead works under a natural
labelling and counts addable pairs with `i < j`.  Keep this convention
difference in mind when comparing the Hastings count `na` between the two.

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

No `sorry`. Not submitted anywhere; local verification artifact.
