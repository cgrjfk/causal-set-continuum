# Screener in Lean (protocol layer 3): pilot + completion

2026-12-24. The manifoldlikeness screening panel (minimal panel) from the
screening paper is formalized as computable Lean 4 definitions plus
machine-checked proofs, connecting to the existing Lean sampler proof
(protocol layer 2, `causal-set-continuum/lean-kernel/`, 122 theorems).
Three items were completed the same day: a DP version of rank/height
(equivalence proved), a rational-number inner/outer formalization of the
d_int numerical window, and consistency checking extended to N=32/64.
One omission in the pilot was also fixed: `dIntDefined` originally lacked
the `f_int = 0 ⇒ NaN` condition (see below).

## Files

- `Screener.lean` — screener definitions and theorems (36). Lean core
  only (no Mathlib dependency); `lean Screener.lean` compiles standalone
  (Lean 4.15.0, same version as lean-kernel).
- `Protocol.lean` — protocol role separation, threshold freezing,
  f_cont, and the zero-event bound (20 theorems).
- `reference_observables.py` — vendored Python reference observables used
  by the exhaustive check.
- `check_consistency.py` / `consistency.json` — per-configuration
  consistency check between Python and the Lean definitions (78/78).
  The generated `Check.lean` is written to a temporary directory at run
  time and is **not** checked into the repository.
- `exhaustive_check.py` / `exhaustive_results.json` — exhaustive
  N=1..7 agreement check (101,659 configurations, 0 mismatches).
- `certificates.py` / `certificates.json` — external numerical
  certificates for the d_int window bracketing.
- `violations/` — six violation-rejection examples plus
  `run_violations.py` regression runner (run locally:
  `python3 violations/run_violations.py`; not part of CI).

## What is formalized

A naturally labelled poset is represented by an adjacency function
`rel : Nat → Nat → Bool` (`rel i j = true` means `i ≺ j`, with the input
convention `i < j`, as in Python).

| Python (pilot.py `observables`) | Lean |
|---|---|
| `rel = A.sum()` | `relCount` (countP over pairs) |
| `nk[0]` (cover count) | `linkCount` (rel with interior = 0) |
| `rank` DP / `height` | `rank` (recursion on labels, termination via attach) / `height`; iterative DP versions `ranksUpTo`/`rankDP`/`heightDP`, proved pointwise equal to the naive versions |
| `link_frac = nk[0]/rel` | integer pair plus cross-multiplication comparisons `linkFracGe/Le` |
| `f_int = num/den` (interval aggregate) | `fIntNum`/`fIntDen` exact integer counts; f_int is their ratio |
| `d_int = d_mm(f_int)`, NaN conditions | `dIntDefined`: ≥5 intervals with interior ≥ max(4, N/16) ∧ denominator > 0 ∧ **numerator > 0** |
| `3.1 ≤ d_int ≤ 4.9` (pass_frac window) | `dIntWindowInner` (sufficient) / `dIntWindowOuter` (necessary): rational bounds on f_int, decided by cross-multiplication |
| panel verdict (finite d_int mandatory) | `panelPass`; DP-computed version `panelPassDP` (proved equal); versions including the d_int window `panelPassDInt`/`panelPassDIntOuter` |

**Pilot omission fixed**: Python's `d_mm(f)` returns NaN when `f ≤ 0`, so
when `f_int = 0` (e.g. a 3-layer layered order: the interior of a large
interval is an antichain, so the numerator is 0), d_int is likewise NaN.
The pilot's `dIntDefined` checked only the interval count and the
denominator, and would have misjudged such configurations as defined;
`0 < fIntNum` has now been added, and `dIntDefined_iff` gives the exact
correspondence with Python's three NaN conditions.

Trade-off: the real-valued inversion of `d_mm` (the Gamma function) is
still not formalized. The numerical window goes through inner/outer
bracketing: `mm_f(d)=Γ(d+1)Γ(d/2)/(2Γ(3d/2))` is strictly decreasing, so
`3.1 ≤ d_int ≤ 4.9 ⟺ mm_f(4.9) ≤ f_int ≤ mm_f(3.1)` (the abstract
monotonicity equivalence is proved in Lean; see below). The thresholds
`mm_f(4.9)=0.046459296334340485…` and `mm_f(3.1)=0.210765845692840177…`
(mpmath at 50 digits, an external numerical certificate, not a Lean
proof) are bracketed by rationals with denominator 10⁹:
`46459296/10⁹ < mm_f(4.9) < 46459297/10⁹` and
`210765845/10⁹ < mm_f(3.1) < 210765846/10⁹` (margin 3–7×10⁻¹⁰ on each
side). Inner uses the inside bounds (sufficient), outer the outside
bounds (necessary); the two can disagree only within the uncertainty
band where f_int is within <10⁻⁹ of a threshold (about <10⁻⁸ in d_int
from the boundary) — **no exact equivalence with the floating-point
computation is claimed**; the error direction and band width are stated
in the definition comments. There is also a Python bisection error
≤11·2⁻⁶⁰ and a float Gamma error, not formalized.

## What is proved (29 public theorems + 7 private helpers, no sorry)

The pilot's original 10:

1. `panelPass_false_of_dInt_undefined` — **undefined d_int ⇒ panel
   rejects**; the mandatory rule is in the definition and cannot be
   skipped;
2. `dIntDefined_of_panelPass` — passing ⇒ d_int is defined;
3. `height_mem_of_panelPass` — passing ⇒ height is in the window;
4. `relCount_pos_of_panelPass` — passing ⇒ at least one relation (a NaN
   link_frac is also rejected);
5. `panelPass_total` — the verdict is a total function / decidable;
6. `rank_pos`, `height_pos` — rank/height ≥ 1 (nonempty);
7. `linkCount_le_relCount` — link count ≤ relation count (link
   fraction ≤ 1);
8. `rank_le`, `height_le` — rank j ≤ j+1, height ≤ n.

19 added in the completion:

9. DP equivalence (6): `ranksUpTo_length`, `ranksUpTo_getD` (entry i of
   the DP table = naive `rank c i`), `ranksUpTo_succ`,
   `rankDP_eq_rank`, `heightDP_eq_height`,
   `panelPassDP_eq_panelPass` — the scalable iterative computation is
   pointwise equal to the naive recursive definition; a single N=64
   configuration takes on the order of seconds (mask representation,
   `lean --run`);
10. d_int definedness/window (10): `dIntDefined_iff` (exact
    characterization of the three NaN conditions),
    `dIntWindowInner_iff`/`dIntWindowOuter_iff` (cross-multiplication
    characterizations), `dIntDefined_of_dIntWindowInner`,
    `dIntWindowOuter_of_inner` (inner ⇒ outer; the uncertainty band is
    the difference between the two),
    `dIntWindowInner_false_of_outer_false`, and the panel versions
    `panelPass_of_panelPassDInt`, `dIntWindowInner_of_panelPassDInt`,
    `panelPassDIntOuter_of_panelPassDInt`,
    `panelPassDInt_false_of_dInt_undefined`;
11. `rankDP_le`, `heightDP_le` (DP versions of the bounds);
12. `window_iff_of_strict_antitone` — **abstract monotonicity
    equivalence**: on any ordered type, for strictly antitone F with
    f = F d, `lo ≤ d ∧ d ≤ hi ⟺ F hi ≤ f ∧ f ≤ F lo` (the order axioms
    are given as hypotheses, since core has no LinearOrder; it holds
    for ℝ). Substituting F=mm_f, lo=3.1, hi=4.9 gives the conversion
    from the window to bounds on f_int; the antitonicity of mm_f itself
    and the threshold values are not proved in Lean (see trade-off).

## What is not proved

- The real value of `d_mm`/`d_int` and its dimension interpretation; the
  strict antitonicity of `mm_f`, the values of the thresholds
  `mm_f(3.1)`/`mm_f(4.9)` (external mpmath certificate), and the Python
  bisection/float errors — the window verdict is therefore an inner
  sufficient / outer necessary bracketing, uncertain when f_int is
  within <10⁻⁹ of a threshold, not an exact equivalence;
- the calibration soundness of the thresholds (a numerical question);
- that the input really is a transitive poset (transitivity/antisymmetry
  of rel are not enforced as structural axioms; the definitions make
  sense for any Bool matrix, matching Python's behavior);
- equivalence of the panel with Python on all configurations (currently
  a sample consistency check, not an equivalence theorem);
- validity invariants of the inputs: `Causet.rel` is an arbitrary Bool
  function (natural labelling / transitivity are external assumptions),
  and `Panel` thresholds carry no denominator-positivity invariant, so a
  malformed threshold (e.g. a zero denominator) is a caller error the
  type system does not catch; the guarantees cover legal inputs with
  legal thresholds;
- protocol layer 1: see the Protocol.lean section at the end (now done).

## Consistency check

`check_consistency.py` (Python side uses `observables` / `sprinkling` /
`layered` / `kr_bipartite` / `random_dag` from
the companion data repository
`github.com/cgrjfk/causal-set-screening-data` (`scripts/estimators.py`;
path parameterised, see `check_consistency.py --help`), with the same panel
thresholds as the pilot: height ∈ [3,10], link_frac ∈ [0.4,0.9], d_int
window [3.1,4.9]): the pilot regression set of 28 configurations at
N=6/8/10/12 plus an extended set of 25 each at N=32/64 (chain/antichain,
KR bipartite p=0.18/0.5, layered K=2/3/4/8, random DAG closure
p=0.01/0.03/0.1, sprinkling d=2/3/4/5), **78 configurations** in total,
with the Lean side computing height via DP. Height, rel, links,
dIntDefined, panel, fIntNum, and fIntDen are compared exactly per
configuration; the window is compared via the implication
inner ⇒ Python ⇒ outer, with the number of exact agreements counted.
Results (actually run 2026-12-24, about 3 minutes):

- **Exact fields agree 78/78, 0 disagreements**; window
  inner=Python=outer also 78/78, panelFull likewise 78/78, and no
  configuration falls in the 10⁻⁹ uncertainty band (in the sample, the
  smallest distance from f_int to the nearest threshold is about 0.011,
  far larger than the band width);
- dIntDefined is true in 24 cases (pilot 5, N=32: 7, N=64: 12), the
  d_int window is true in 5 cases (all sprinklings: one N=32 d3, one
  N=64 d3 plus three d4), the panel passes 10 cases, panelFull passes
  5 cases;
- layered K=3 (N=32/64) is exactly the empirical witness of the pilot
  omission: fIntNum=0, interval counts 121/441, denominator >0, Python
  d_int=NaN, and the fixed Lean likewise judges it undefined (before the
  fix it would have been misjudged as defined).

See `consistency.json` for details (summary plus per-configuration
values from both sides).

## Protocol layer 1: role separation / threshold freezing / f_cont / zero-event bound (Protocol.lean)

Added 2026-12-24. The "protocol layer 1 not yet done" item under "What
is not proved" above is superseded by this section. `Protocol.lean`
imports `Screener.lean` (the layer-3 panel) and uses Lean core only (no
Mathlib; core 4.15 has no `Rat`/`Real`, so rationals are
numerator/denominator pairs plus cross-multiplication, in the same style
as Screener's link-fraction comparisons). Compilation:

```bash
lean -o Screener.olean Screener.lean
LEAN_PATH=. lean Protocol.lean   # prints #eval examples: 0 / 5 / false
```

No sorry (`#print axioms zero_event_bound` shows only the three standard
axioms propext / Classical.choice / Quot.sound). 20 theorems in total
(13 public + 7 private helpers).

### What is proved

**1. Role separation, typed.** `CalibrationSet` / `DiscoverySet` /
`HeldOutSet` are public type aliases for private implementation
structures, marked `irreducible`, so external code cannot unfold them
to reach the fields; raw data enters through explicit labelling via
`declareCalibration` / `declareDiscovery` / `declareHeldOut` (the trusted
boundary). The `FrozenThreshold` implementation constructor is likewise
private, and its only source outside the module is
`freezeThreshold : CalibrationSet → (List Causet → Panel) → FrozenThreshold`
— the calibration procedure itself is arbitrary (a constant procedure
will do); what the protocol constrains is its **input type**. `verdict`
accepts only a `FrozenThreshold`, not a bare `Panel`; a `HeldOutSet` can
only be `evaluate`d (computing f_cont), a `DiscoverySet` only `explore`d,
and the module contains no conversion function of any kind from
HeldOut/Discovery to Calibration or from Panel to FrozenThreshold. There
are also `verdict_freezeThreshold_const` (a constant calibration procedure
freezes exactly that panel) and
`verdict_false_of_dInt_undefined` (the layer-3 mandatory finite-d_int
rule still holds after freezing).

**2. f_cont.** On a finite weighted ensemble,
`fCont = passWeight / totalWeight` (weights are natural numbers: counts,
or integerized MCMC weights; total weight > 0 required). Theorems:
`passWeight_le_totalWeight`, `zero_le_fCont`, `fCont_le_one` (i.e.
0 ≤ f_cont ≤ 1), `passWeight_eq_zero_of_none_pass` (none pass ⇒
numerator 0), `passWeight_eq_totalWeight_of_all_pass` (all pass ⇒
numerator = denominator), and the held-out evaluation version
`evaluate_mem`. Computable example: weights 2/3/5 with the odd ones
passing ⇒ f_cont = 7/10 (verified by `decide`).

**3. Zero-event bound, with constant exactly 3, and no exp.**
`zero_event_bound`: if the per-block pass probability is p = a/d, there
are B blocks, and the zero-event probability satisfies (1-p)^B ≥ 1/20
(integerized: `d^B ≤ 20 * (d-a)^B`), then `B * a ≤ 3 * d`, i.e.
p ≤ 3/B. The contrapositive form `zero_event_lt_of_gt`: B·p > 3 ⇒ the
zero-event probability is < 1/20 (the zero event is rejected at the 5%
level); `zero_event_bound_frac` is the rational version a/d ≤ 3/B. The
proof does not use the analytic (1-p)^B ≤ exp(-pB), but the elementary
rational inequality `(1-p)^B * (1 + B*p/K)^K ≤ 1` (for any K; `key_ineq`,
proved from Bernoulli's inequality `bernoulli` plus induction on B, with
the intermediate step `core_ineq` being (1-p)(1+p/K)^K ≤ 1). Taking
K = 1100 makes (1 + 3/K)^K ≥ 20 — the finite integer inequality
`20 * 1100^1100 ≤ 1103^1100` is checked by `decide`. The constant 3 still
originates from -ln 0.05 ≈ 2.996 < 3, but the proof contains no exp/log
and assumes no analytic fact.

### What is not proved

- That the three datasets in a real experiment are indeed disjoint /
  independent, and that blocks are approximately independent — these are
  experimental-design and physical assumptions, outside the scope of the
  formalization; physical conclusions (whether a manifold phase exists,
  etc.) are likewise out of scope.
- Labelling honesty: `declare*` is the trusted boundary, and labelling
  held-out data as calibration data cannot be prevented at the type
  level (as in any type system); what is guaranteed is the data flow
  **after** labelling — downstream code cannot route HeldOut/Discovery
  into threshold construction through the public interface. Residual
  bypass, disclosed: explicit unfolding (`delta HeldOutSet at h; cases h`)
  still extracts the ensemble and completes a violation chain without
  axioms. The formalisation therefore prevents direct typed routing and
  ordinary misuse; deliberate extraction through explicit unfolding
  remains possible and reviewable, not prevented. Semantic bypasses
  (constant calibration panels, oracle-then-human choice) likewise
  remain possible.
- The statistical soundness of the calibration procedure (whether the
  threshold is set correctly); a per-item consistency check of f_cont
  against Python's balanced-ensemble weights (currently definition plus
  properties; how the weights are computed from MCMC samples is not
  formalized); estimation of p itself (the zero-event bound takes p as
  given).

### How to demonstrate that "violations cannot be written"

A legal-flow example is in `Protocol.lean` (`exampleCalibration` →
`freezeThreshold` → `evaluate` on `exampleHeldOut`; `#eval` prints
f_cont numerator 0, denominator 5 — the toy configurations are too small,
d_int is undefined, so all are rejected). Six violation spellings live
as independent files in `violations/` and are regression-tested by
`violations/run_violations.py`: each must fail to compile for its
intended type/interface reason —

1. `freezeThreshold held exampleCalibrate` (setting the threshold from
   the held-out set): `application type mismatch … held has type
   HeldOutSet but is expected to have type CalibrationSet`;
2. likewise with the discovery set: `DiscoverySet` vs `CalibrationSet`
   type mismatch;
3. `⟨p⟩ : FrozenThreshold` (bare Panel bypassing calibration):
   `constructor for Protocol.FrozenThreshold is marked as private`;
4. `verdict p c` (verdict with a bare Panel): `Panel` vs
   `FrozenThreshold` type mismatch;
5. `held.ensemble` (reading the held-out configurations back out to
   relabel them): private-field error;
6. extraction via `HeldOutSet.casesOn`: blocked by the private
   implementation structure. (The residual `delta`+`cases` unfolding
   bypass above is not blocked and is disclosed, not tested as a
   rejection.)

That is, a violation is not "not allowed to be written"; written out, it
does not pass type checking.
