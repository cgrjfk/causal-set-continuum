# Causal-set MCMC kernel — Lean 4 formalisation

Formal verification (Lean 4.15.0 + Mathlib v4.15.0) of the corrected
addable/remove-cover MCMC kernel for sampling finite causal sets with target
weight `π(R) ∝ exp (β * S R)`, as implemented in
`causal-set-continuum/fix-run/code/fix.c` (`--mode addable`) and validated by
exact enumeration in `fix-run/code/exact.py`.

## Build

Toolchain: Lean 4.15.0 (installed via elan to `~/.elan`), Mathlib v4.15.0
(shallow clone in `.lake/packages/mathlib`, oleans fetched with
`lake exe cache get` inside that directory).  Verified compile:

```sh
cd .lake/packages/mathlib
export LEAN_PATH=$(lake env printenv LEAN_PATH)
lean ~/workspace/causal-set-lean/CausalSet/Kernel.lean   # exit 0, no warnings
```

`lakefile.lean`/`lean-toolchain` are present for a standard `lake build`
in a fresh checkout with network access to fetch dependencies.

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
