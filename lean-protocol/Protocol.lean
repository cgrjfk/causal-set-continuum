import Screener

/-!
# Target-blind protocol, formalized (ring 1)

Formalizes the first ring of the screening protocol — the part that, until
now, was only a convention in the Python scripts:

* **Role separation by type.**  Calibration / discovery / held-out data are
  three different opaque types (`CalibrationSet`, `DiscoverySet`,
  `HeldOutSet`: private implementation structures behind irreducible
  aliases — see the role-separation section for why plain private
  structures were not enough).
  A `FrozenThreshold` can only be produced by `freezeThreshold`, whose
  input type is `CalibrationSet`; the panel verdict function accepts only
  `FrozenThreshold`, not a raw `Screener.Causet.Panel`.  There is no
  function in this module converting a held-out (or discovery) set into a
  calibration set or into a threshold, and no eliminator/projection at
  the public interface extracts their contents for relabelling, so
  "tune the thresholds on the held-out set" does not typecheck as a
  data-flow (see the commented-out violations at the end of the
  dataset section; threshold *provenance* via a trivial constant
  calibration procedure is explicitly not guaranteed).
* **`f_cont`.**  The weight fraction of a finite weighted ensemble that
  passes the panel, as an exact rational (numerator/denominator pair,
  compared by cross-multiplication — Lean core 4.15 has no `Rat`/`Real`,
  and this project deliberately has no Mathlib dependency, matching
  `Screener.lean`'s style).  Bounds `0 ≤ f_cont ≤ 1` are proved.
* **Zero-event bound.**  If `B` (approximately) independent blocks each
  pass with probability `p = a/d` and the zero-event probability
  `(1-p)^B` is at least `1/20`, then `B * a ≤ 3 * d`, i.e. `p ≤ 3/B`.
  This is the usual `P_pass ≲ 3/B` 95% one-sided bound
  (`-ln 0.05 ≈ 2.996 < 3`), proved here with **no `exp`/`log` at all**:
  the analytic inequality `(1-p)^B ≤ exp(-pB)` is replaced by the
  elementary rational inequality `(1-p)^B * (1 + B*p/K)^K ≤ 1`
  (Bernoulli + induction on `B`, see `key_ineq`), with `K = 1100`
  chosen so that `(1 + 3/K)^K ≥ 20`, a finite integer inequality
  checked by `decide`.  The constant in the conclusion is exactly `3`.

What is *not* formalized: that the three datasets really are disjoint /
independent in the physical experiment, that blocks are independent, or
any physics conclusion.  Labelling raw data with `declareCalibration` /
`declareDiscovery` / `declareHeldOut` is the trusted boundary (like
reading a file); the type system then enforces the flow *after*
labelling.  See README.md for the full proved / not-proved list.

Compile (from this directory):
  lean -o Screener.olean Screener.lean
  LEAN_PATH=. lean Protocol.lean
-/

namespace Protocol

open Screener

/-! ## Exact rationals as numerator/denominator pairs -/

/-- A nonnegative rational `num / den`, kept unreduced.
    Lean core has no `Rat`, so — as in `Screener.lean`'s link-fraction
    comparisons — inequalities are by cross-multiplication. -/
structure Frac where
  num : Nat
  den : Nat
  den_pos : 0 < den

/-- `x ≤ y` for rationals, by cross-multiplication. -/
def Frac.le (x y : Frac) : Prop :=
  x.num * y.den ≤ y.num * x.den

instance : LE Frac := ⟨Frac.le⟩

namespace Frac

/-- The rational `0`. -/
def zero : Frac := ⟨0, 1, Nat.one_pos⟩

/-- The rational `1`. -/
def one : Frac := ⟨1, 1, Nat.one_pos⟩

theorem zero_le (x : Frac) : zero ≤ x := by
  show 0 * x.den ≤ x.num * 1
  simp

end Frac

/-! ## `f_cont`: passing weight fraction of a finite weighted ensemble -/

/-- Total weight of a weighted ensemble.  Weights are naturals
    (counts, or MCMC weights scaled to integers). -/
def totalWeight {α : Type} : List (α × Nat) → Nat
  | [] => 0
  | (_, w) :: xs => w + totalWeight xs

/-- Weight of the ensemble members passing the predicate. -/
def passWeight {α : Type} (pass : α → Bool) : List (α × Nat) → Nat
  | [] => 0
  | (x, w) :: xs => (if pass x then w else 0) + passWeight pass xs

/-- **`f_cont`**: the fraction of the ensemble's weight that passes.
    In the study this is the balanced-ensemble weight fraction passing
    the manifoldlikeness panel.  Requires positive total weight. -/
def fCont {α : Type} (ens : List (α × Nat)) (pass : α → Bool)
    (h : 0 < totalWeight ens) : Frac :=
  ⟨passWeight pass ens, totalWeight ens, h⟩

/-- Passing weight never exceeds total weight. -/
theorem passWeight_le_totalWeight {α : Type} (pass : α → Bool)
    (ens : List (α × Nat)) : passWeight pass ens ≤ totalWeight ens := by
  induction ens with
  | nil => simp [passWeight, totalWeight]
  | cons x xs ih =>
      obtain ⟨x, w⟩ := x
      simp only [passWeight, totalWeight]
      by_cases hx : pass x = true <;> simp [hx] <;> omega

/-- `f_cont ≤ 1`. -/
theorem fCont_le_one {α : Type} (ens : List (α × Nat)) (pass : α → Bool)
    (h : 0 < totalWeight ens) : fCont ens pass h ≤ Frac.one := by
  show passWeight pass ens * 1 ≤ 1 * totalWeight ens
  simp [passWeight_le_totalWeight]

/-- `0 ≤ f_cont`. -/
theorem zero_le_fCont {α : Type} (ens : List (α × Nat)) (pass : α → Bool)
    (h : 0 < totalWeight ens) : Frac.zero ≤ fCont ens pass h :=
  Frac.zero_le _

/-- If nothing passes, the passing weight — hence `f_cont`'s numerator —
    is `0`. -/
theorem passWeight_eq_zero_of_none_pass {α : Type} (pass : α → Bool)
    (ens : List (α × Nat))
    (h : ∀ x w, (x, w) ∈ ens → pass x = false) :
    passWeight pass ens = 0 := by
  induction ens with
  | nil => rfl
  | cons x xs ih =>
      obtain ⟨x, w⟩ := x
      have hx : pass x = false := h x w (by simp)
      have ih' := ih (fun y v hy => h y v (List.mem_cons_of_mem _ hy))
      simp [passWeight, hx, ih']

/-- If everything passes, `f_cont`'s numerator equals its denominator
    (i.e. `f_cont = 1` as a rational value). -/
theorem passWeight_eq_totalWeight_of_all_pass {α : Type} (pass : α → Bool)
    (ens : List (α × Nat))
    (h : ∀ x w, (x, w) ∈ ens → pass x = true) :
    passWeight pass ens = totalWeight ens := by
  induction ens with
  | nil => rfl
  | cons x xs ih =>
      obtain ⟨x, w⟩ := x
      have hx : pass x = true := h x w (by simp)
      have ih' := ih (fun y v hy => h y v (List.mem_cons_of_mem _ hy))
      simp [passWeight, totalWeight, hx, ih']

/-- Worked `f_cont` example, checked by computation:
    weights 2, 3, 5 with the odd entries passing give `f_cont = 7/10`. -/
example :
    (fCont [(1, 2), (2, 3), (3, 5)] (fun n => n % 2 == 1) (by decide)).num = 7
    ∧ (fCont [(1, 2), (2, 3), (3, 5)] (fun n => n % 2 == 1) (by decide)).den
      = 10 := by
  decide

/-! ## Role separation: calibration / discovery / held-out

The three dataset types and `FrozenThreshold` are **opaque at the
public interface**: each is a public type alias for a `private`
implementation structure, and the alias is marked `irreducible` at the
end of this section.  This design is the result of an adversarial API
audit (see README.md): with plain structures having private
constructors/fields, Lean still generates public eliminators
(`HeldOutSet.casesOn`, `.rec`, …), and downstream code could use them
to read the held-out ensemble back out, relabel it as calibration
data, and freeze thresholds from it — a complete violation chain that
compiled.  `private` hides names; it does not hide eliminators.
With a private implementation type behind an irreducible alias, the
eliminator names do not exist at the public interface at all.

Raw data enters through the explicit `declare*` labelling functions
(the trusted boundary); after that, the only operations are the ones
below.  In particular:

* `freezeThreshold` accepts only `CalibrationSet`;
* `verdict` accepts only `FrozenThreshold` (not a raw `Panel`) —
  note this constrains the `verdict` entry point; the screener's own
  `Causet.panelPass` remains public, as it must for the screener's
  other uses, so judging with a raw panel is possible *outside* the
  protocol interface and is not claimed otherwise;
* `HeldOutSet` can only be *evaluated* against a frozen threshold;
* no conversion `HeldOutSet → CalibrationSet`,
  `DiscoverySet → CalibrationSet`, or direct `Panel → FrozenThreshold`
  constructor is provided.  Two semantic caveats, stated plainly:
  (i) any panel can still be frozen via a trivial calibration
  (empty calibration set + constant procedure) — the guarantee is
  about data-flow typing, not about threshold provenance or quality;
  (ii) `evaluate`/`explore`/`verdict` are oracles: observing their
  outputs and then choosing a constant calibration procedure is a
  human information-flow channel that no type system here closes.
  Both belong to the empirical-integrity layer, not the interface
  guarantee. -/

/-- Implementation of `CalibrationSet` (private: not nameable outside
    this module, so its constructor, field and eliminators are all
    unavailable downstream). -/
private structure CalibrationImpl where
  configs : List Causet

/-- Data used to fix the panel thresholds (e.g. sprinklings).
    Opaque alias; marked `irreducible` below. -/
def CalibrationSet : Type := CalibrationImpl

/-- Implementation of `DiscoverySet`. -/
private structure DiscoveryImpl where
  configs : List Causet

/-- Data used for exploration (choosing directions, sanity checks).
    Cannot be used to freeze thresholds. -/
def DiscoverySet : Type := DiscoveryImpl

/-- Implementation of `HeldOutSet`. -/
private structure HeldOutImpl where
  ensemble : List (Causet × Nat)

/-- Data reserved for final validation: a weighted ensemble
    (the balanced ensemble whose passing weight fraction is `f_cont`).
    Can only be evaluated against an already-frozen threshold. -/
def HeldOutSet : Type := HeldOutImpl

/-- Implementation of `FrozenThreshold`. -/
private structure FrozenImpl where
  panel : Causet.Panel

/-- Panel thresholds after calibration: frozen.  Outside this module
    the only source is `freezeThreshold` applied to a
    `CalibrationSet` (modulo the trivial-calibration caveat above:
    the *type* of the input is constrained, not the procedure). -/
def FrozenThreshold : Type := FrozenImpl

/-- Trusted boundary: label raw configurations as calibration data. -/
def declareCalibration (configs : List Causet) : CalibrationSet :=
  ⟨configs⟩

/-- Trusted boundary: label raw configurations as discovery data. -/
def declareDiscovery (configs : List Causet) : DiscoverySet :=
  ⟨configs⟩

/-- Trusted boundary: label a raw weighted ensemble as held-out data. -/
def declareHeldOut (ensemble : List (Causet × Nat)) : HeldOutSet :=
  ⟨ensemble⟩

/-- **Freeze thresholds from calibration data only.**
    `calibrate` is the calibration procedure (e.g. read off height /
    link-fraction windows from sprinklings); the protocol constrains
    its *input type*, not the procedure itself.  A constant procedure
    is allowed — what is ruled out is feeding it held-out data
    *as data* (directly, or extracted through an eliminator). -/
def freezeThreshold (cal : CalibrationSet)
    (calibrate : List Causet → Causet.Panel) : FrozenThreshold :=
  ⟨calibrate cal.configs⟩

/-- Panel verdict under a frozen threshold.  Note the argument type:
    a raw `Causet.Panel` cannot be passed to *this* entry point.
    (`Causet.panelPass` itself remains public in `Screener.lean`.) -/
def verdict (t : FrozenThreshold) (c : Causet) : Bool :=
  Causet.panelPass c t.panel

/-- A constant calibration procedure freezes exactly that panel:
    the verdict under the frozen threshold is the panel verdict.
    (This theorem also documents the trivial-calibration caveat:
    provenance of the panel is *not* part of the guarantee.) -/
theorem verdict_freezeThreshold_const (cal : CalibrationSet)
    (p : Causet.Panel) (c : Causet) :
    verdict (freezeThreshold cal (fun _ => p)) c
      = Causet.panelPass c p :=
  rfl

/-- The mandatory-finite-`d_int` rule (ring 3) survives freezing:
    undefined `d_int` rejects under any frozen threshold. -/
theorem verdict_false_of_dInt_undefined (t : FrozenThreshold) (c : Causet)
    (h : Causet.dIntDefined c = false) : verdict t c = false :=
  Causet.panelPass_false_of_dInt_undefined c t.panel h

/-- Explore discovery data under a frozen threshold: per-configuration
    verdicts.  Exploration output (`List Bool`) has no typed path back
    to `FrozenThreshold`; using it to *choose* a later constant
    calibration procedure is the oracle channel noted above. -/
def explore (dis : DiscoverySet) (t : FrozenThreshold) : List Bool :=
  dis.configs.map (verdict t)

/-- Total weight of a held-out ensemble.  This aggregate is the one
    quantity exposed about a `HeldOutSet`, so that the positivity
    hypothesis of `evaluate` can be stated at the public interface
    without naming the private ensemble. -/
def heldOutWeight (held : HeldOutSet) : Nat :=
  totalWeight held.ensemble

/-- Evaluate the held-out ensemble: its `f_cont` under the frozen
    threshold.  This is the only operation on a `HeldOutSet`. -/
def evaluate (held : HeldOutSet) (t : FrozenThreshold)
    (h : 0 < heldOutWeight held) : Frac :=
  fCont held.ensemble (verdict t) h

/-- Held-out `f_cont` is a genuine fraction: `0 ≤ f_cont ≤ 1`. -/
theorem evaluate_mem (held : HeldOutSet) (t : FrozenThreshold)
    (h : 0 < heldOutWeight held) :
    Frac.zero ≤ evaluate held t h ∧ evaluate held t h ≤ Frac.one :=
  ⟨zero_le_fCont _ _ _, fCont_le_one _ _ _⟩

/-! ### Legal use, end to end (compiles and runs)

Calibration sprinklings (here: a 3-chain and a 3-antichain) fix a
height window; the threshold is frozen; only then is the held-out
ensemble evaluated. -/

/-- Toy calibration configurations: 3-chain and 3-antichain. -/
def exampleCalibration : CalibrationSet :=
  declareCalibration [
    ⟨3, fun i j => i < j⟩,          -- chain
    ⟨3, fun _ _ => false⟩]          -- antichain

/-- Toy calibration procedure: height window from the calibration set,
    link-fraction window `[0, 1]`. -/
def exampleCalibrate (configs : List Causet) : Causet.Panel where
  hLo := 1
  hHi := configs.foldl (fun acc c => max acc (Causet.height c)) 0
  lfLoNum := 0
  lfLoDen := 1
  lfHiNum := 1
  lfHiDen := 1

/-- The frozen threshold for the example. -/
def exampleThreshold : FrozenThreshold :=
  freezeThreshold exampleCalibration exampleCalibrate

/-- Toy held-out ensemble with weights. -/
def exampleHeldOut : HeldOutSet :=
  declareHeldOut [(⟨3, fun i j => i < j⟩, 2), (⟨3, fun _ _ => false⟩, 3)]

/-- The example held-out ensemble has positive total weight
    (proved inside the module, where the ensemble is visible;
    downstream code uses this lemma instead of `decide` on the
    private ensemble). -/
theorem exampleHeldOut_weight_pos : 0 < heldOutWeight exampleHeldOut := by
  decide

-- Runs: both toy configurations are too small for `d_int` to be defined,
-- so the panel rejects both and held-out `f_cont = 0/5`.
#eval (evaluate exampleHeldOut exampleThreshold
  exampleHeldOut_weight_pos).num  -- 0
#eval (evaluate exampleHeldOut exampleThreshold
  exampleHeldOut_weight_pos).den  -- 5
#eval verdict exampleThreshold ⟨3, fun i j => i < j⟩              -- false

example :
    (evaluate exampleHeldOut exampleThreshold
      exampleHeldOut_weight_pos).num = 0 := by
  decide

/-! ### Violations that do not compile

The following are commented out because they are type errors — that is
the point.  (Verified by compiling them in a separate file importing
this module; see the adversarial audit in README.md / api-audit.md.)

```lean
-- (1) Tune thresholds on the held-out set:
def cheat1 (held : HeldOutSet) : FrozenThreshold :=
  freezeThreshold held exampleCalibrate
-- error: type mismatch — `held` has type `HeldOutSet`,
--        but `freezeThreshold` expects `CalibrationSet`.

-- (2) Tune thresholds on the discovery set:
def cheat2 (dis : DiscoverySet) : FrozenThreshold :=
  freezeThreshold dis exampleCalibrate
-- error: type mismatch — `DiscoverySet` vs `CalibrationSet`.

-- (3) Bypass calibration with a hand-made panel (direct construction):
def cheat3 (p : Causet.Panel) : FrozenThreshold := ⟨p⟩
-- error: no public constructor.  (Freezing `p` via a constant
--        calibration procedure *is* possible — see the caveat in
--        the section header; provenance is not guaranteed.)

-- (4) Judge with a raw (unfrozen) panel through the protocol entry:
def cheat4 (p : Causet.Panel) (c : Causet) : Bool := verdict p c
-- error: type mismatch — `verdict` expects `FrozenThreshold`.
--        (`Causet.panelPass c p` itself is public screener API.)

-- (5) Read the held-out configurations back out to relabel them:
def cheat5 (held : HeldOutSet) : CalibrationSet :=
  declareCalibration (held.ensemble.map Prod.fst)
-- error: no field `ensemble` at the public interface.

-- (6) Extract via the structure eliminator (the audit finding that
--     forced this design; with plain private structures this
--     compiled and completed the violation chain):
def cheat6 (held : HeldOutSet) : List (Causet × Nat) :=
  HeldOutSet.casesOn held (fun e => e)
-- error: `HeldOutSet.casesOn` does not exist — `HeldOutSet` is an
--        irreducible alias for a private implementation type.
```

Caveats, stated plainly: code *inside* this file is trusted, and
whoever labels raw data with `declare*` must label it honestly.
Downstream, the guarantee is exactly this: direct typed routing of
held-out/discovery data into threshold construction is rejected, and
the eliminator/projection routes that would extract the data for
relabelling do not exist at the public interface.  It is not a
guarantee about threshold provenance (trivial calibration), about
human use of oracle outputs, or about `unsafe`/axiom escape hatches
in downstream code (the latter are detectable: `#print axioms` and
CI greps for `axiom`/`unsafe`). -/

-- Seal the four opaque types: from here on (including downstream
-- modules) the aliases do not unfold during elaboration.
attribute [irreducible] CalibrationSet DiscoverySet HeldOutSet
  FrozenThreshold

/-! ## Zero-event bound: `P_pass ≤ 3/B` with no `exp`

Statement (scaled-integer form): if `p = a/d` is the per-block pass
probability, `B` the number of blocks, and the zero-event probability
satisfies `(1-p)^B ≥ 1/20` — i.e. `d^B ≤ 20 * (d-a)^B` — then
`B * a ≤ 3 * d`, i.e. `B * p ≤ 3`, i.e. `p ≤ 3/B`.

Proof replaces `(1-p)^B ≤ exp(-pB)` by the elementary inequality
`(1-p)^B * (1 + B*p/K)^K ≤ 1` for any `K` (`key_ineq`), proved by
Bernoulli's inequality plus induction on `B`.  With `K = 1100`,
`(1 + 3/K)^K ≥ 20` (finite integer check), so `B*p > 3` would force
`(1-p)^B < 1/20`, contradiction.  The constant `3` is exact; no
analytic facts are assumed. -/

/-- Bernoulli's inequality, scaled-integer form:
    `(1 - a/D)^n ≥ 1 - n*a/D`, cross-multiplied to naturals:
    `D^(n+1) ≤ D * (D-a)^n + n * a * D^n`. -/
private theorem bernoulli (D a n : Nat) (ha : a ≤ D) :
    D ^ (n + 1) ≤ D * (D - a) ^ n + n * a * D ^ n := by
  induction n with
  | zero => simp
  | succ n ih =>
      have hX : (D - a) ^ n ≤ D ^ n :=
        Nat.pow_le_pow_left (Nat.sub_le D a) n
      have hmul := Nat.mul_le_mul_left D ih
      have e1 : D * D ^ (n + 1) = D ^ (n + 2) := Nat.pow_succ'.symm
      have e2 : D * (D * (D - a) ^ n + n * a * D ^ n)
          = D * D * (D - a) ^ n + n * a * D ^ (n + 1) := by
        rw [Nat.mul_add, Nat.pow_succ]
        congr 1 <;> ac_rfl
      have e3 : D * D * (D - a) ^ n
          = D * (D - a) ^ (n + 1) + a * D * (D - a) ^ n := by
        have hD : D = (D - a) + a := (Nat.sub_add_cancel ha).symm
        calc D * D * (D - a) ^ n
            = D * ((D - a) + a) * (D - a) ^ n := by rw [← hD]
          _ = D * (D - a) * (D - a) ^ n + D * a * (D - a) ^ n := by
              rw [Nat.mul_add, Nat.add_mul]
          _ = D * (D - a) ^ (n + 1) + a * D * (D - a) ^ n := by
              rw [Nat.pow_succ]; congr 1 <;> ac_rfl
      have hstep : D * D * (D - a) ^ n
          ≤ D * (D - a) ^ (n + 1) + a * D ^ (n + 1) := by
        have hle : a * D * (D - a) ^ n ≤ a * D ^ (n + 1) := by
          rw [Nat.pow_succ]
          calc a * D * (D - a) ^ n ≤ a * D * D ^ n :=
                Nat.mul_le_mul_left _ hX
            _ = a * (D ^ n * D) := by ac_rfl
        omega
      have e4 : (n + 1) * a * D ^ (n + 1)
          = n * a * D ^ (n + 1) + a * D ^ (n + 1) := by
        rw [Nat.add_mul, Nat.one_mul, Nat.add_mul]
      show D ^ (n + 2) ≤ D * (D - a) ^ (n + 1) + (n + 1) * a * D ^ (n + 1)
      omega

/-- `(D + a) * (D - a) ≤ D * D` (i.e. `D^2 - a^2 ≤ D^2`). -/
private theorem prod_le (D a : Nat) (ha : a ≤ D) :
    (D + a) * (D - a) ≤ D * D := by
  obtain ⟨t, rfl⟩ := Nat.exists_eq_add_of_le ha
  have h1 : a + t - a = t := by omega
  rw [h1]
  simp only [Nat.add_mul, Nat.mul_add]
  have h2 : t * a = a * t := Nat.mul_comm t a
  omega

/-- Cancellation of a positive right factor. -/
private theorem le_of_mul_le_mul_right' {a b c : Nat} (hc : 0 < c)
    (h : a * c ≤ b * c) : a ≤ b := by
  apply Nat.le_of_mul_le_mul_left _ hc
  rwa [Nat.mul_comm c a, Nat.mul_comm c b]

/-- Strict monotonicity of powers (positive exponent). -/
private theorem pow_lt_pow_left' {a b n : Nat} (h : a < b) (hn : 0 < n) :
    a ^ n < b ^ n := by
  induction n with
  | zero => omega
  | succ n ih =>
      cases n with
      | zero => simpa using h
      | succ n =>
          have ih' := ih (Nat.succ_pos n)
          rw [Nat.pow_succ, Nat.pow_succ]
          exact Nat.mul_lt_mul_of_lt_of_le ih' (Nat.le_of_lt h)
            (Nat.lt_of_le_of_lt (Nat.zero_le a) h)

/-- Core step: `(1-p) * (1 + p/K)^K ≤ 1`, scaled by `p = a/d`:
    `(d-a) * (K*d + a)^K ≤ d * (K*d)^K`.
    Proof: `(1 + p/K)(1 - p/K) ≤ 1` raised to `K`, combined with
    Bernoulli `(1 - p/K)^K ≥ 1 - p`. -/
private theorem core_ineq (K a d : Nat) (hK : 0 < K) (hd : 0 < d)
    (had : a < d) : (d - a) * (K * d + a) ^ K ≤ d * (K * d) ^ K := by
  have ha : a ≤ d := Nat.le_of_lt had
  have haD : a ≤ K * d :=
    Nat.le_trans ha (Nat.le_mul_of_pos_left d hK)
  have hbern := bernoulli (K * d) a K haD
  have hbern' : K * (d - a) * (K * d) ^ K ≤ K * d * (K * d - a) ^ K := by
    have e : K * (d - a) * (K * d) ^ K + K * a * (K * d) ^ K
        = (K * d) ^ (K + 1) := by
      calc K * (d - a) * (K * d) ^ K + K * a * (K * d) ^ K
          = K * ((d - a) + a) * (K * d) ^ K := by
            rw [Nat.mul_add, Nat.add_mul]
        _ = K * d * (K * d) ^ K := by rw [Nat.sub_add_cancel ha]
        _ = (K * d) ^ (K + 1) := Nat.pow_succ'.symm
    omega
  have hprodK : (K * d + a) ^ K * (K * d - a) ^ K
      ≤ (K * d) ^ K * (K * d) ^ K := by
    have h := Nat.pow_le_pow_left (prod_le (K * d) a haD) K
    simpa only [Nat.mul_pow] using h
  have hF : 0 < K * d * (K * d - a) ^ K := by
    apply Nat.mul_pos (Nat.mul_pos hK hd)
    apply Nat.pow_pos
    have : d ≤ K * d := Nat.le_mul_of_pos_left d hK
    omega
  apply Nat.le_of_mul_le_mul_left _ hF
  calc K * d * (K * d - a) ^ K * ((d - a) * (K * d + a) ^ K)
      = (d - a) * (K * d) * ((K * d + a) ^ K * (K * d - a) ^ K) := by
        ac_rfl
    _ ≤ (d - a) * (K * d) * ((K * d) ^ K * (K * d) ^ K) :=
        Nat.mul_le_mul_left _ hprodK
    _ = d * (K * d) ^ K * (K * (d - a) * (K * d) ^ K) := by ac_rfl
    _ ≤ d * (K * d) ^ K * (K * d * (K * d - a) ^ K) :=
        Nat.mul_le_mul_left _ hbern'
    _ = K * d * (K * d - a) ^ K * (d * (K * d) ^ K) := by ac_rfl

/-- Induction step for `key_ineq`:
    `(1-p) * (1 + (B+1)*p/K)^K ≤ (1 + B*p/K)^K`, scaled. -/
private theorem step_ineq (K B a d : Nat) (ha : a ≤ d) :
    (d - a) * (K * d + (B + 1) * a) ^ K ≤ d * (K * d + B * a) ^ K := by
  by_cases hK : K = 0
  · subst hK; simp
  by_cases hd : d = 0
  · subst hd
    have : a = 0 := by omega
    subst this; simp
  by_cases had : a = d
  · subst had; simp
  have hK' : 0 < K := Nat.pos_of_ne_zero hK
  have hd' : 0 < d := Nat.pos_of_ne_zero hd
  have had' : a < d := Nat.lt_of_le_of_ne ha had
  have hcore := core_ineq K a d hK' hd' had'
  have hX : K * d ≤ K * d + B * a := Nat.le_add_right _ _
  have hbase : (K * d + (B + 1) * a) * (K * d)
      ≤ (K * d + B * a) * (K * d + a) := by
    have e1 : K * d + (B + 1) * a = (K * d + B * a) + a := by
      have h : (B + 1) * a = B * a + a := by
        rw [Nat.add_mul, Nat.one_mul]
      omega
    rw [e1]
    have hle : a * (K * d) ≤ a * (K * d + B * a) :=
      Nat.mul_le_mul_left a hX
    calc ((K * d + B * a) + a) * (K * d)
        = (K * d + B * a) * (K * d) + a * (K * d) := Nat.add_mul _ _ _
      _ ≤ (K * d + B * a) * (K * d) + a * (K * d + B * a) :=
          Nat.add_le_add_left hle _
      _ = (K * d + B * a) * (K * d + a) := by
          rw [Nat.mul_comm a (K * d + B * a), ← Nat.mul_add]
  have hpow : (K * d + (B + 1) * a) ^ K * (K * d) ^ K
      ≤ (K * d + B * a) ^ K * (K * d + a) ^ K := by
    have h := Nat.pow_le_pow_left hbase K
    simpa only [Nat.mul_pow] using h
  apply le_of_mul_le_mul_right' (c := (K * d) ^ K)
    (Nat.pow_pos (Nat.mul_pos hK' hd'))
  calc (d - a) * (K * d + (B + 1) * a) ^ K * (K * d) ^ K
      = (d - a) * ((K * d + (B + 1) * a) ^ K * (K * d) ^ K) := by ac_rfl
    _ ≤ (d - a) * ((K * d + B * a) ^ K * (K * d + a) ^ K) :=
        Nat.mul_le_mul_left _ hpow
    _ = (K * d + B * a) ^ K * ((d - a) * (K * d + a) ^ K) := by ac_rfl
    _ ≤ (K * d + B * a) ^ K * (d * (K * d) ^ K) :=
        Nat.mul_le_mul_left _ hcore
    _ = d * (K * d + B * a) ^ K * (K * d) ^ K := by ac_rfl

/-- **Key inequality** (the `exp`-free replacement for
    `(1-p)^B ≤ exp(-pB)`): for every `K`,
    `(1-p)^B * (1 + B*p/K)^K ≤ 1`, scaled by `p = a/d` to naturals:
    `(d-a)^B * (K*d + B*a)^K ≤ d^B * (K*d)^K`. -/
private theorem key_ineq (K B a d : Nat) (ha : a ≤ d) :
    (d - a) ^ B * (K * d + B * a) ^ K ≤ d ^ B * (K * d) ^ K := by
  induction B with
  | zero => simp
  | succ B ih =>
      have hstep := step_ineq K B a d ha
      calc (d - a) ^ (B + 1) * (K * d + (B + 1) * a) ^ K
          = (d - a) ^ B * ((d - a) * (K * d + (B + 1) * a) ^ K) := by
            rw [Nat.pow_succ]; ac_rfl
        _ ≤ (d - a) ^ B * (d * (K * d + B * a) ^ K) :=
            Nat.mul_le_mul_left _ hstep
        _ = d * ((d - a) ^ B * (K * d + B * a) ^ K) := by ac_rfl
        _ ≤ d * (d ^ B * (K * d) ^ K) := Nat.mul_le_mul_left _ ih
        _ = d ^ (B + 1) * (K * d) ^ K := by
            rw [Nat.pow_succ]; ac_rfl

-- Allow `decide` to evaluate the finite check `20 * 1100^1100 ≤ 1103^1100`.
set_option exponentiation.threshold 10000
set_option maxRecDepth 10000

/-- **Zero-event bound.**  If the zero-event probability `(1 - a/d)^B`
    is at least `1/20` (scaled: `d^B ≤ 20 * (d-a)^B`), then
    `B * a ≤ 3 * d` — i.e. with `p = a/d`, `p ≤ 3/B`.
    This is the 95% one-sided bound `P_pass ≲ 3/B`; the constant `3`
    is exact (`-ln 0.05 ≈ 2.996 < 3` is where it comes from, but no
    `exp`/`log` is used in the proof: `K = 1100` and the finite check
    `20 * 1100^1100 ≤ 1103^1100`, i.e. `(1 + 3/1100)^1100 ≥ 20`). -/
theorem zero_event_bound {B a d : Nat} (hd : 0 < d) (ha : a ≤ d)
    (hzero : d ^ B ≤ 20 * (d - a) ^ B) : B * a ≤ 3 * d := by
  have hnot : ¬ 3 * d < B * a := by
    intro hlt
    have hkey := key_ineq 1100 B a d ha
    have hbase : d * 1103 < 1100 * d + B * a := by
      have e : d * 1103 = 1100 * d + 3 * d := by
        calc d * 1103 = d * (1100 + 3) := rfl
          _ = 1100 * d + 3 * d := by
              rw [Nat.mul_add]; congr 1 <;> ac_rfl
      omega
    have hpowlt : d ^ 1100 * 1103 ^ 1100
        < (1100 * d + B * a) ^ 1100 := by
      have h := pow_lt_pow_left' hbase (show 0 < 1100 by decide)
      rwa [Nat.mul_pow] at h
    have hnum : 20 * 1100 ^ 1100 ≤ 1103 ^ 1100 := by decide
    have h1 : d ^ B * (d ^ 1100 * 1103 ^ 1100)
        < d ^ B * (1100 * d + B * a) ^ 1100 :=
      (Nat.mul_lt_mul_left (Nat.pow_pos hd)).mpr hpowlt
    have h2 : d ^ B * (d ^ 1100 * (20 * 1100 ^ 1100))
        ≤ d ^ B * (d ^ 1100 * 1103 ^ 1100) :=
      Nat.mul_le_mul_left _ (Nat.mul_le_mul_left _ hnum)
    have h3 : d ^ B * (1100 * d + B * a) ^ 1100
        ≤ 20 * ((d - a) ^ B * (1100 * d + B * a) ^ 1100) := by
      calc d ^ B * (1100 * d + B * a) ^ 1100
          ≤ (20 * (d - a) ^ B) * (1100 * d + B * a) ^ 1100 :=
            Nat.mul_le_mul_right _ hzero
        _ = 20 * ((d - a) ^ B * (1100 * d + B * a) ^ 1100) := by ac_rfl
    have h4 : 20 * ((d - a) ^ B * (1100 * d + B * a) ^ 1100)
        ≤ 20 * (d ^ B * (1100 * d) ^ 1100) :=
      Nat.mul_le_mul_left 20 hkey
    have e : d ^ B * (d ^ 1100 * (20 * 1100 ^ 1100))
        = 20 * (d ^ B * (1100 * d) ^ 1100) := by
      rw [Nat.mul_pow]; ac_rfl
    omega
  omega

/-- Contrapositive form: if `B * p > 3` (scaled: `3 * d < B * a`),
    the zero-event probability is below `1/20`
    (scaled: `20 * (d-a)^B < d^B`) — observing zero events then
    rejects at the 5% level. -/
theorem zero_event_lt_of_gt {B a d : Nat} (hd : 0 < d) (ha : a ≤ d)
    (h : 3 * d < B * a) : 20 * (d - a) ^ B < d ^ B := by
  have h' : d ^ B ≤ 20 * (d - a) ^ B → B * a ≤ 3 * d :=
    zero_event_bound hd ha
  omega

/-- The bound in rational form: `p = a/d ≤ 3/B` as `Frac`s. -/
theorem zero_event_bound_frac {B a d : Nat} (hd : 0 < d) (hB : 0 < B)
    (ha : a ≤ d) (hzero : d ^ B ≤ 20 * (d - a) ^ B) :
    (⟨a, d, hd⟩ : Frac) ≤ ⟨3, B, hB⟩ := by
  have h := zero_event_bound hd ha hzero
  show a * B ≤ 3 * d
  calc a * B = B * a := Nat.mul_comm a B
    _ ≤ 3 * d := h

/-- Sanity check of the bound at a concrete point, by computation:
    `B = 100` blocks, `p = 1/25` gives `(24/25)^100 < 1/20`
    (since `B * p = 4 > 3`), while `p = 1/50` is not excluded. -/
example : 20 * (25 - 1) ^ 100 < 25 ^ 100 := by decide

end Protocol
