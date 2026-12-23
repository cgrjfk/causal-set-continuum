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

No `sorry`. Not submitted anywhere; local verification artifact.
