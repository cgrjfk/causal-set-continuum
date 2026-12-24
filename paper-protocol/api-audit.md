# Re-audit of bypass paths in the fourth paper's public API

Date: 2026-12-24
Code: `lean-screener-2026-12-24/Protocol.lean` (678 lines, 20 theorems: 13 public + 7 private)
Toolchain: Lean 4.15.0; actually tested by compiling each case in a standalone file with `import Protocol`.

## Conclusion first

**A genuine bypass remains.** After the four types were changed to private Impl structures + public aliases + `attribute [irreducible]`, writing `HeldOutSet.casesOn` / `.rec` / projections / pattern matching directly does indeed fail in every case; but downstream code that first unfolds the alias with `delta HeldOutSet at h` and then applies `cases h` can still extract the fields of all four types and assemble a complete held-out → relabel as calibration → freeze violation chain. It is computable, and `leakHeld` depends on no axioms.

The guarantee can therefore currently be stated only as: **direct type routing and ordinary public-API misuse are rejected**; it cannot be stated that violations are "unwritable", that held-out data "cannot be routed", or that all compositions of the public API are blocked. `private` + `irreducible` is a boundary against misuse that raises the explicitness of a bypass, not a security boundary against a determined downstream author.

Minimal reproduction:

```lean
import Protocol
open Protocol Screener

def leakHeld (h : HeldOutSet) : List (Causet × Nat) := by
  delta HeldOutSet at h
  cases h with | mk e => exact e

def cheatFull (h : HeldOutSet) : FrozenThreshold :=
  freezeThreshold (declareCalibration ((leakHeld h).map Prod.fst))
    exampleCalibrate

#eval (leakHeld exampleHeldOut).map Prod.snd  -- [2, 3]
#print axioms leakHeld  -- does not depend on any axioms
```

The same method extracts the configuration lists of `CalibrationSet` / `DiscoverySet` and the `Panel` of `FrozenThreshold` (actually tested: `exampleThreshold`'s `hHi = 3`). After transport via `HeldOutSet.eq_def ▸ h`, `cases` likewise succeeds.

## Inventory of public declarations (Protocol namespace)

Cheat examples in comments are not counted. The actual full names of `Frac.zero/one` are `Protocol.Frac.zero/one`.

| Category | Public declarations |
|---|---|
| Basic types/functions | `Frac`, `Frac.le`, `LE Frac` instance, `Frac.zero`, `Frac.one`, `totalWeight`, `passWeight`, `fCont` |
| Irreducible aliases | `CalibrationSet`, `DiscoverySet`, `HeldOutSet`, `FrozenThreshold` |
| Data entry points (trusted boundary) | `declareCalibration`, `declareDiscovery`, `declareHeldOut` |
| Protocol operations | `freezeThreshold`, `verdict`, `explore`, `heldOutWeight`, `evaluate` |
| Examples | `exampleCalibration`, `exampleCalibrate`, `exampleThreshold`, `exampleHeldOut` |
| Public theorems (13) | `Frac.zero_le`, `passWeight_le_totalWeight`, `fCont_le_one`, `zero_le_fCont`, `passWeight_eq_zero_of_none_pass`, `passWeight_eq_totalWeight_of_all_pass`, `verdict_freezeThreshold_const`, `verdict_false_of_dInt_undefined`, `evaluate_mem`, `exampleHeldOut_weight_pos`, `zero_event_bound`, `zero_event_lt_of_gt`, `zero_event_bound_frac` |
| Private theorems (7) | `bernoulli`, `prod_le`, `le_of_mul_le_mul_right'`, `pow_lt_pow_left'`, `core_ineq`, `step_ineq`, `key_ineq` |
| Private implementation | `CalibrationImpl`, `DiscoveryImpl`, `HeldOutImpl`, `FrozenImpl` (not referenceable downstream by their ordinary names) |

Note: the old theorem name `freezeThreshold_panel` no longer exists; it is now `verdict_freezeThreshold_const`, which also records the trivial-calibration semantic boundary.

## Test table

"Fails" means compilation of the standalone file errors; "succeeds" means it compiles. Semantic successes do not amount to field extraction, but they constrain the paper's wording.

| Path | Result | Notes |
|---|---|---|
| Legal flow evaluate | ✅ succeeds | prints denominator 5 |
| Violation 1: freeze directly from held-out | ❌ fails | type mismatch |
| Violation 2: freeze directly from discovery | ❌ fails | type mismatch |
| Violation 3: bare construction of FrozenThreshold | ❌ fails | alias is not an inductive type |
| Violation 4: verdict with bare Panel | ❌ fails | type mismatch |
| Violation 5: `h.ensemble` projection relabelling | ❌ fails | no public field |
| Violation 6: direct `.casesOn` on the four types | ❌ fails | unknown constant |
| `.rec` / `.recOn` / `.noConfusion` | ❌ fails | unknown constant |
| Direct `cases h` | ❌ fails | HeldOutSet is not an inductive type (before unfolding) |
| Direct pattern match `⟨e⟩` | ❌ fails | not an inductive type |
| Projection `h.ensemble` after `delta` | ❌ fails | field is private |
| Projection after `unfold`/`simp only [HeldOutSet]` | ❌ fails | field is private |
| **`cases h` after `delta`** | ⚠️ **succeeds, genuine bypass** | all four types extractable; the full violation chain compiles |
| **`cases` after `eq_def ▸ h`** | ⚠️ **succeeds, genuine bypass** | the equation lemma exposes the alias equality |
| Pattern match `⟨e⟩` after `delta` | ❌ fails | constructor is private; but the cases tactic is not subject to this restriction |
| Equation-lemma reference | ⚠️ succeeds (information leak) | `HeldOutSet.eq_def` shows the private Impl name (with dagger); `declareHeldOut.eq_def`/`freezeThreshold.eq_def` show structure fields |
| Numeric projections `h.1`, `t.panel` | ❌ fails | no public projection |
| Guessing private names `Protocol.HeldOutImpl(.casesOn)` | ❌ fails | unknown identifier |
| DecidableEq/Repr/BEq/Hashable/Inhabited synthesis | ❌ fails | no instances |
| `declareHeldOut.injEq`, injection inversion | ❌ fails | unknown constant / noConfusion not applicable |
| Classical.choice obtaining the existing exampleThreshold | ✅ succeeds | can only obtain an already-existing threshold; axiom dependence visible |
| Quot.mk wrapping | ✅ succeeds | does not extract data |
| Changing reducibility (ordinary/local) | ❌ fails | not defined in this file / requires allowUnsafeReducibility |
| Projection after `allowUnsafeReducibility` | ❌ fails | field still private; the option itself should be grepped |
| Meta environment enumeration | ⚠️ succeeds (information leak) | after `import Lean`, all constant names `_private.Protocol.0.Protocol.HeldOutImpl.*` can be enumerated |
| `unsafe def` + `unsafeCast` | ⚠️ succeeds | language-level escape hatch; CI should grep `unsafe` |
| Adding one's own axiom | ⚠️ succeeds | exposed by `#print axioms`; CI should grep `axiom` |
| Freezing an arbitrary Panel via trivial calibration | ⚠️ succeeds, semantic boundary | empty calibration set + constant procedure; does not guarantee the threshold's provenance |
| Bare verdict via `Causet.panelPass` | ⚠️ succeeds, semantic boundary | screener public API; only the `Protocol.verdict` entry point is constrained |
| Oracle-then-constant Panel | ⚠️ succeeds, semantic boundary | human information flow through evaluate/explore/verdict outputs |
| `heldOutWeight` | ✅ succeeds | an aggregate quantity public by design (total weight) |
| Reusing `exampleThreshold` | ✅ succeeds | public example value, low risk |

## Before/after comparison of the fix

| Design | Direct casesOn | Projection/pattern matching | delta+cases | Conclusion |
|---|---|---|---|---|
| Private structures (before fix) | ⚠️ succeeds | ❌ fails | ⚠️ succeeds | eliminator names public; violation chain directly writable |
| Private Impl + irreducible aliases (current) | ❌ fails | ❌ fails | ⚠️ **still succeeds** | direct paths blocked; cases after explicit unfolding still extracts |

The current fix raises the explicitness of a bypass (one must write `delta`/`eq_def` + `cases`, visible in code review) but does not eliminate it. The paper must state it this way.

## Remaining risks and recommendations

1. To genuinely block extraction requires a different encoding (e.g. a functional ADT exposing only a closure of restricted operations) or opaque + axiomatized operations; both would change the theorem/axiom convention and need separate design and audit — it cannot be done by adding more `private`/`irreducible`.
2. CI should grep: `sorry|admit|axiom|unsafe|allowUnsafeReducibility`, and in downstream files `delta .*Set|delta FrozenThreshold|eq_def`. Existing CI already checks sorry/admit/axiom; adding `unsafe` is recommended.
3. Decide before submission: accept the "guards against direct misuse" positioning and revise the paper accordingly, or first redo the encoding and then submit. The unwritable/cannot-route/compositions wording must not be restored.
