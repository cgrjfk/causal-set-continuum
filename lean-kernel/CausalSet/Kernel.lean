import Mathlib

/-!
# Formal verification of the addable/remove-cover MCMC kernel for causal sets

This file formalises, in Lean 4 / Mathlib, the corrected Monte Carlo move set
used for sampling finite causal sets (strict partial orders) with target
weight `π(R) ∝ exp (β * S R)`:

* **Add move.** Choose uniformly among *addable* pairs `(i, j)`: incomparable
  pairs with `past(i) ⊆ past(j)` and `future(j) ⊆ future(i)`.  Adding the
  single relation `i < j` then preserves transitivity, and adds *exactly one*
  relation (no transitive-closure cascade).
* **Remove move.** Choose uniformly among *cover* relations (links)
  `i ⋖ j` and delete that single relation.
* **Hastings acceptance.** With `na` = number of addable pairs and
  `L` = number of covers, an add is accepted with probability
  `min 1 (exp (β ΔS) * na / L')` and a removal with
  `min 1 (exp (β ΔS) * L / na')`, matching `fix-run/code/fix.c`
  (`--mode addable`) and `fix-run/code/exact.py`.

Main results:

1. Structural reversibility: adding an addable pair creates a cover, removing
   a cover creates an addable pair, and the two moves are exact inverses
   (`addable_insert_cover`, `cover_remove_addable`, `remove_insert`,
   `insert_remove`).  This is precisely what the original
   closure-add/cover-delete kernel lacked.
2. Connectivity: every finite poset reaches the empty poset by successive
   cover deletions, adjacency is symmetric, hence the move graph on posets
   is connected (`reachable_empty`, `connected`).
3. Detailed balance: the abstract Metropolis–Hastings identity
   (`mh_detailed_balance`), instantiated to the add/remove pair with the
   Hastings count ratio above (`add_remove_detailed_balance`), and the
   consequence that a detailed-balance kernel leaves `π` stationary
   (`stationary_of_detailed_balance`).
4. The full transition kernel `kernelP` on the finite state space of
   posets, with rejection self-loop, the `na = 0` / `L = 0` boundary cases,
   and Hastings counts bound to the actual addable/cover finset
   cardinalities: entrywise nonnegative and row-stochastic
   (`kernelP_nonneg`, `kernelP_row`), full-matrix detailed balance
   (`kernelP_detailed_balance`), stationarity of the normalised target
   (`targetDist_stationary`), and positivity on every move-graph edge
   (`kernelP_pos_of_adj`, hence irreducibility with `connected`).
5. Aperiodicity witness: cover-free states (in particular the empty
   poset) have self-loop probability at least `1 / 2`
   (`kernelP_aperiodic_witness`).
6. The naturally labelled kernel on `Fin N` counting addable/cover
   pairs only for `i < j` -- the production C convention -- with the
   same full-matrix detailed balance, stationarity, connectivity,
   edge positivity and aperiodicity witness (`kernelNatP_*`,
   `connected_nat`).
7. An executable kernel (`execKernelQ` on finite sets of related pairs,
   rational transition probabilities given acceptance oracles) with a
   proved refinement to `kernelNatP`
   (`execKernelQ_cast_eq_kernelNatP`), hence detailed balance for the
   executable kernel (`execKernelQ_detailed_balance`).  The only
   non-executable ingredient isolated by the refinement is the real
   exponential inside the Hastings acceptance.
   Approximate oracles are also covered: oracle errors within `ε`
   perturb off-diagonal entries by at most `ε / 2` and every entry by
   at most `ε` (`execKernelQ_approx_offdiag`, `execKernelQ_approx`;
   the diagonal, fed by both branches, is the worst case).
-/

open Finset

namespace CausalSet

variable {α : Type*}

/-- A (strict) partial order, i.e. a finite causal set when `α` is finite. -/
def IsPoset (R : α → α → Prop) : Prop :=
  (∀ a, ¬ R a a) ∧ ∀ a b c, R a b → R b c → R a c

/-- `(i, j)` is addable: incomparable, `past(i) ⊆ past(j)` and
`future(j) ⊆ future(i)`.  Adding the single relation `i < j` is then
transitive and adds exactly one relation. -/
def Addable (R : α → α → Prop) (i j : α) : Prop :=
  i ≠ j ∧ ¬ R i j ∧ ¬ R j i ∧ (∀ k, R k i → R k j) ∧ (∀ k, R j k → R i k)

/-- `(i, j)` is a cover relation (link): `i < j` with nothing strictly
between. -/
def Cover (R : α → α → Prop) (i j : α) : Prop :=
  R i j ∧ ∀ k, ¬ (R i k ∧ R k j)

/-- Insert the single relation `i < j`. -/
def insertRel (R : α → α → Prop) (i j : α) : α → α → Prop :=
  fun a b => R a b ∨ (a = i ∧ b = j)

/-- Delete the single relation `i < j`. -/
def removeRel (R : α → α → Prop) (i j : α) : α → α → Prop :=
  fun a b => R a b ∧ ¬ (a = i ∧ b = j)

/-! ## Structural reversibility -/

theorem insertRel_poset {R : α → α → Prop} {i j : α}
    (hR : IsPoset R) (h : Addable R i j) : IsPoset (insertRel R i j) := by
  obtain ⟨hij, hnij, hnji, hpast, hfut⟩ := h
  constructor
  · intro a ha
    rcases ha with h1 | ⟨rfl, rfl⟩
    · exact hR.1 a h1
    · exact hij rfl
  · intro a b c hab hbc
    rcases hab with hab | ⟨e1, e2⟩ <;> rcases hbc with hbc | ⟨e3, e4⟩
    · exact Or.inl (hR.2 a b c hab hbc)
    · subst e3; subst e4; exact Or.inl (hpast a hab)
    · subst e1; subst e2; exact Or.inl (hfut c hbc)
    · subst e1; subst e2; subst e4; exact absurd e3.symm hij

theorem removeRel_poset {R : α → α → Prop} {i j : α}
    (hR : IsPoset R) (hcov : Cover R i j) : IsPoset (removeRel R i j) := by
  constructor
  · intro a ha; exact hR.1 a ha.1
  · intro a b c hab hbc
    refine ⟨hR.2 a b c hab.1 hbc.1, ?_⟩
    rintro ⟨rfl, rfl⟩
    exact hcov.2 b ⟨hab.1, hbc.1⟩

theorem remove_insert {R : α → α → Prop} {i j : α} (h : ¬ R i j) :
    removeRel (insertRel R i j) i j = R := by
  funext a b
  apply propext
  constructor
  · rintro ⟨h1 | ⟨rfl, rfl⟩, h2⟩
    · exact h1
    · exact absurd ⟨rfl, rfl⟩ h2
  · intro h1
    refine ⟨Or.inl h1, ?_⟩
    rintro ⟨rfl, rfl⟩
    exact h h1

theorem insert_remove {R : α → α → Prop} {i j : α} (h : R i j) :
    insertRel (removeRel R i j) i j = R := by
  funext a b
  apply propext
  constructor
  · rintro (⟨h1, -⟩ | ⟨rfl, rfl⟩)
    · exact h1
    · exact h
  · intro h1
    by_cases h2 : a = i ∧ b = j
    · exact Or.inr h2
    · exact Or.inl ⟨h1, h2⟩

/-- After adding an addable pair, it is a cover relation of the new poset:
the reverse remove move exists. -/
theorem addable_insert_cover {R : α → α → Prop} {i j : α}
    (hR : IsPoset R) (h : Addable R i j) : Cover (insertRel R i j) i j := by
  obtain ⟨hij, hnij, hnji, hpast, hfut⟩ := h
  refine ⟨Or.inr ⟨rfl, rfl⟩, ?_⟩
  rintro k ⟨hik, hkj⟩
  rcases hik with hik | ⟨e1, e2⟩
  · rcases hkj with hkj | ⟨e3, e4⟩
    · exact hnij (hR.2 i k j hik hkj)
    · subst e3; exact hR.1 k hik
  · subst e2
    rcases hkj with hkj | ⟨e3, -⟩
    · exact hR.1 k hkj
    · exact hij e3.symm

/-- After removing a cover relation, the pair is addable in the new poset:
the reverse add move exists.  Together with `addable_insert_cover` this is
the reversibility the original closure-add kernel lacked. -/
theorem cover_remove_addable {R : α → α → Prop} {i j : α}
    (hR : IsPoset R) (h : Cover R i j) : Addable (removeRel R i j) i j := by
  obtain ⟨hijR, hcov⟩ := h
  have hij : i ≠ j := by rintro rfl; exact hR.1 i hijR
  refine ⟨hij, fun hh => hh.2 ⟨rfl, rfl⟩, ?_, ?_, ?_⟩
  · rintro ⟨hji, -⟩
    exact hR.1 i (hR.2 i j i hijR hji)
  · intro k hk
    refine ⟨hR.2 k i j hk.1 hijR, ?_⟩
    rintro ⟨e1, -⟩
    subst e1; exact hR.1 _ hk.1
  · intro k hk
    refine ⟨hR.2 i j k hijR hk.1, ?_⟩
    rintro ⟨-, e2⟩
    subst e2; exact hR.1 _ hk.1

/-! ## Connectivity of the move graph -/

/-- One step of the move graph: add an addable pair or remove a cover. -/
def Adj (R S : α → α → Prop) : Prop :=
  ∃ i j, (Addable R i j ∧ S = insertRel R i j) ∨
    (Cover R i j ∧ S = removeRel R i j)

/-- Reachability in the move graph. -/
inductive Reach : (α → α → Prop) → (α → α → Prop) → Prop where
  | refl (R : α → α → Prop) : Reach R R
  | step {R T S : α → α → Prop} : Adj R T → Reach T S → Reach R S

theorem Reach.trans {R S T : α → α → Prop} (h1 : Reach R S) (h2 : Reach S T) :
    Reach R T := by
  induction h1 with
  | refl => exact h2
  | step hadj _ ih => exact Reach.step hadj (ih h2)

/-- Adjacency is symmetric, by structural reversibility. -/
theorem Adj.symm {R S : α → α → Prop} (hR : IsPoset R) (h : Adj R S) :
    Adj S R := by
  obtain ⟨i, j, (⟨hadd, rfl⟩ | ⟨hcov, rfl⟩)⟩ := h
  · exact ⟨i, j, Or.inr ⟨addable_insert_cover hR hadd,
      (remove_insert hadd.2.1).symm⟩⟩
  · exact ⟨i, j, Or.inl ⟨cover_remove_addable hR hcov,
      (insert_remove hcov.1).symm⟩⟩

theorem Adj.poset {R S : α → α → Prop} (hR : IsPoset R) (h : Adj R S) :
    IsPoset S := by
  obtain ⟨i, j, (⟨hadd, rfl⟩ | ⟨hcov, rfl⟩)⟩ := h
  · exact insertRel_poset hR hadd
  · exact removeRel_poset hR hcov

theorem Reach.symm {R S : α → α → Prop} (hR : IsPoset R) (h : Reach R S) :
    Reach S R := by
  induction h with
  | refl R => exact Reach.refl R
  | @step R T S hadj hreach ih =>
    exact Reach.trans (ih (Adj.poset hR hadj))
      (Reach.step (Adj.symm hR hadj) (Reach.refl _))

section Finite
variable [Fintype α] [DecidableEq α]

open Classical in
/-- The finite set of related pairs. -/
noncomputable def pairs (R : α → α → Prop) : Finset (α × α) :=
  Finset.univ.filter (fun p => R p.1 p.2)

omit [DecidableEq α] in
theorem mem_pairs {R : α → α → Prop} {p : α × α} :
    p ∈ pairs R ↔ R p.1 p.2 := by
  simp [pairs]

theorem pairs_removeRel {R : α → α → Prop} {i j : α} :
    pairs (removeRel R i j) = (pairs R).erase (i, j) := by
  ext ⟨a, b⟩
  simp [mem_pairs, removeRel, Prod.ext_iff]
  tauto

omit [DecidableEq α] in
/-- A nonempty finite poset has a cover relation: take a related pair whose
open interval is minimal. -/
theorem exists_cover {R : α → α → Prop} (hR : IsPoset R)
    (hne : ∃ i j, R i j) : ∃ i j, Cover R i j := by
  classical
  -- interval (i, j) as a finset
  set interval : α × α → Finset α :=
    fun p => Finset.univ.filter (fun k => R p.1 k ∧ R k p.2) with hinterval
  obtain ⟨⟨i, j⟩, hij, hmin⟩ :=
    Finset.exists_min_image (pairs R) (fun p => (interval p).card)
      (by obtain ⟨a, b, hab⟩ := hne
          exact ⟨(a, b), mem_pairs.mpr hab⟩)
  rw [mem_pairs] at hij
  refine ⟨i, j, hij, ?_⟩
  rintro k ⟨hik, hkj⟩
  -- interval (i, k) ⊊ interval (i, j), contradicting minimality
  have hsub : interval (i, k) ⊂ interval (i, j) := by
    constructor
    · intro x hx
      simp only [hinterval, mem_filter, mem_univ, true_and] at hx ⊢
      exact ⟨hx.1, hR.2 x k j hx.2 hkj⟩
    · intro hle
      have hk : k ∈ interval (i, j) := by
        simp [hinterval, hik, hkj]
      have := hle hk
      simp only [hinterval, mem_filter, mem_univ, true_and] at this
      exact hR.1 k this.2
  have hcard := Finset.card_lt_card hsub
  have := hmin (i, k) (mem_pairs.mpr hik)
  omega

/-- Every finite poset reaches the empty poset by deleting covers one at a
time.  Proof by strong induction on the number of related pairs. -/
theorem reachable_empty (R : α → α → Prop) (hR : IsPoset R) :
    Reach R (fun _ _ => False) := by
  classical
  -- strong induction on the pair count
  suffices h : ∀ n, ∀ R : α → α → Prop, IsPoset R → (pairs R).card = n →
      Reach R (fun _ _ => False) from h _ R hR rfl
  intro n
  induction n using Nat.strong_induction_on with
  | _ n ih =>
    intro R hR hcard
    by_cases hne : ∃ i j, R i j
    · obtain ⟨i, j, hcov⟩ := exists_cover hR hne
      have hlt : (pairs (removeRel R i j)).card < n := by
        rw [pairs_removeRel, ← hcard]
        exact Finset.card_erase_lt_of_mem (mem_pairs.mpr hcov.1)
      exact Reach.step ⟨i, j, Or.inr ⟨hcov, rfl⟩⟩
        (ih _ hlt _ (removeRel_poset hR hcov) rfl)
    · push_neg at hne
      have : R = (fun _ _ => False) := by
        funext a b
        exact propext ⟨fun h => (hne a b h).elim, fun h => h.elim⟩
      rw [this]
      exact Reach.refl _

/-- The move graph on finite posets is connected: any two posets are joined
by a sequence of addable-add / cover-remove moves (via the empty poset). -/
theorem connected {R S : α → α → Prop} (hR : IsPoset R) (hS : IsPoset S) :
    Reach R S :=
  Reach.trans (reachable_empty R hR)
    (Reach.symm hS (reachable_empty S hS))

end Finite

/-! ## Detailed balance -/

/-- Abstract Metropolis–Hastings detailed balance: for target weights `w`
and proposal probabilities `q`, the acceptance probability
`min 1 (w y * q y x / (w x * q x y))` makes the flow symmetric. -/
theorem mh_detailed_balance {ι : Type*} (w : ι → ℝ) (q : ι → ι → ℝ)
    (hw : ∀ x, 0 < w x) (hq : ∀ x y, 0 ≤ q x y) (x y : ι) :
    w x * (q x y * min 1 (w y * q y x / (w x * q x y))) =
      w y * (q y x * min 1 (w x * q x y / (w y * q y x))) := by
  set a := w x * q x y with ha
  set b := w y * q y x with hb
  have ha0 : 0 ≤ a := mul_nonneg (hw x).le (hq x y)
  have hb0 : 0 ≤ b := mul_nonneg (hw y).le (hq y x)
  have key : ∀ u v : ℝ, 0 ≤ u → 0 ≤ v → u * min 1 (v / u) = min u v := by
    intro u v hu hv
    rcases eq_or_lt_of_le hu with rfl | hu'
    · simp [min_eq_left hv]
    · rw [mul_min_of_nonneg _ _ hu, mul_one, mul_div_cancel₀ v (ne_of_gt hu')]
  have e1 : w x * (q x y * min 1 (w y * q y x / (w x * q x y)))
      = a * min 1 (b / a) := by ring
  have e2 : w y * (q y x * min 1 (w x * q x y / (w y * q y x)))
      = b * min 1 (a / b) := by ring
  rw [e1, e2, key a b ha0 hb0, key b a hb0 ha0, min_comm]

/-- Detailed balance for one add/remove pair of the causal-set kernel,
exactly as implemented: from `R`, an addable pair is proposed with
probability `(1/2) / na` and accepted with
`min 1 (exp (β (S R' - S R)) * na / L')`; from `R' = insertRel R i j`, the
cover `(i, j)` is proposed with probability `(1/2) / L'` and accepted with
`min 1 (exp (β (S R - S R')) * L' / na)`.  The `π`-weighted flows agree,
where `π ∝ exp (β S)`.  Here `na > 0` is the number of addable pairs of
`R` and `L' > 0` the number of covers of `R'` (both positive: `(i, j)`
itself witnesses each). -/
theorem add_remove_detailed_balance
    (S : (α → α → Prop) → ℝ) (β : ℝ)
    {R : α → α → Prop} {i j : α} (hadd : Addable R i j)
    (na L' : ℕ) (hna : 0 < na) (hL' : 0 < L') :
    Real.exp (β * S R) *
        ((1 / 2) / na * min 1 (Real.exp (β * (S (insertRel R i j) - S R)) *
          (na / L' : ℝ))) =
      Real.exp (β * S (insertRel R i j)) *
        ((1 / 2) / L' * min 1 (Real.exp (β * (S R - S (insertRel R i j))) *
          (L' / na : ℝ))) := by
  classical
  -- Reduce to the abstract MH identity with w = exp (β S),
  -- q R R' = (1/2)/na, q R' R = (1/2)/L'.
  have h := mh_detailed_balance
    (fun T : α → α → Prop => Real.exp (β * S T))
    (fun T U : α → α → Prop =>
      if T = R ∧ U = insertRel R i j then (1 / 2) / na
      else if T = insertRel R i j ∧ U = R then (1 / 2) / L'
      else 0)
    (fun T => Real.exp_pos _)
    (by
      intro T U
      dsimp only
      split_ifs
      · positivity
      · positivity
      · exact le_rfl)
    R (insertRel R i j)
  -- R ≠ insertRel R i j since (i, j) is addable, so both proposal
  -- values in `h` simplify to (1/2)/na and (1/2)/L'.
  have hRR : R ≠ insertRel R i j := by
    intro he
    apply hadd.2.1
    rw [he]
    exact Or.inr ⟨rfl, rfl⟩
  simp only [hRR, Ne.symm hRR, and_false, false_and, if_false, if_true,
      and_true, true_and] at h
  have e1 : Real.exp (β * (S (insertRel R i j) - S R)) * (na / L' : ℝ)
      = Real.exp (β * S (insertRel R i j)) * (1 / 2 / L') /
        (Real.exp (β * S R) * (1 / 2 / na)) := by
    rw [show β * (S (insertRel R i j) - S R)
        = β * S (insertRel R i j) - β * S R by ring, Real.exp_sub]
    field_simp
    ring
  have e2 : Real.exp (β * (S R - S (insertRel R i j))) * (L' / na : ℝ)
      = Real.exp (β * S R) * (1 / 2 / na) /
        (Real.exp (β * S (insertRel R i j)) * (1 / 2 / L')) := by
    rw [show β * (S R - S (insertRel R i j))
        = β * S R - β * S (insertRel R i j) by ring, Real.exp_sub]
    field_simp
    ring
  rw [e1, e2]
  exact h

/-- A kernel satisfying detailed balance with respect to `π` leaves `π`
stationary (finite state space, row-stochastic `P`). -/
theorem stationary_of_detailed_balance {ι : Type*} [Fintype ι]
    (π : ι → ℝ) (P : ι → ι → ℝ)
    (hdb : ∀ x y, π x * P x y = π y * P y x)
    (hrow : ∀ x, ∑ y, P x y = 1) (y : ι) :
    ∑ x, π x * P x y = π y := by
  calc ∑ x, π x * P x y = ∑ x, π y * P y x :=
        Finset.sum_congr rfl fun x _ => hdb x y
    _ = π y * ∑ x, P y x := by rw [Finset.mul_sum]
    _ = π y := by rw [hrow y, mul_one]

/-! ## The full transition kernel

We now assemble the single-move results above into the complete transition
matrix `P` on the finite state space of posets, exactly as implemented:
at each step, flip a fair coin between the add branch and the remove branch;
within a branch choose uniformly among the addable pairs (resp. covers) and
accept with the Hastings probability; if a branch has no moves
(`na = 0` or `L = 0`), or the proposal is rejected, stay put.  The
rejection/self-loop mass is defined as the remainder `1 - acceptedMass`,
so row-stochasticity is a theorem, not an assumption. -/

/-- The state space: finite posets on `α`. -/
abbrev PosetState (α : Type*) := {R : α → α → Prop // IsPoset R}

noncomputable instance [Fintype α] : Fintype (PosetState α) := by
  classical
  exact Subtype.fintype _

noncomputable instance : DecidableEq (PosetState α) := Classical.decEq _

section FullKernel
variable [Fintype α] (S : (α → α → Prop) → ℝ) (β : ℝ)

open Classical in
/-- All addable pairs of `R`, as a finset. -/
noncomputable def addablePairs (R : α → α → Prop) : Finset (α × α) :=
  Finset.univ.filter (fun p => Addable R p.1 p.2)

open Classical in
/-- All cover pairs of `R`, as a finset. -/
noncomputable def coverPairs (R : α → α → Prop) : Finset (α × α) :=
  Finset.univ.filter (fun p => Cover R p.1 p.2)

theorem mem_addablePairs {R : α → α → Prop} {p : α × α} :
    p ∈ addablePairs R ↔ Addable R p.1 p.2 := by
  simp [addablePairs]

theorem mem_coverPairs {R : α → α → Prop} {p : α × α} :
    p ∈ coverPairs R ↔ Cover R p.1 p.2 := by
  simp [coverPairs]

/-- `na R`: the number of addable pairs of `R` (the Hastings count). -/
noncomputable def naCount (R : α → α → Prop) : ℕ := (addablePairs R).card

/-- `L R`: the number of cover relations of `R` (the Hastings count). -/
noncomputable def coverCount (R : α → α → Prop) : ℕ := (coverPairs R).card

theorem naCount_pos_of_addable {R : α → α → Prop} {i j : α}
    (h : Addable R i j) : 0 < naCount R :=
  Finset.card_pos.mpr ⟨(i, j), mem_addablePairs.mpr h⟩

theorem coverCount_pos_of_cover {R : α → α → Prop} {i j : α}
    (h : Cover R i j) : 0 < coverCount R :=
  Finset.card_pos.mpr ⟨(i, j), mem_coverPairs.mpr h⟩

theorem naCount_eq_zero_iff {R : α → α → Prop} :
    naCount R = 0 ↔ ∀ i j, ¬ Addable R i j := by
  constructor
  · intro h i j hadd
    exact absurd h (ne_of_gt (naCount_pos_of_addable hadd))
  · intro h
    unfold naCount
    rw [Finset.card_eq_zero]
    ext p
    simp [mem_addablePairs, h p.1 p.2]

theorem coverCount_eq_zero_iff {R : α → α → Prop} :
    coverCount R = 0 ↔ ∀ i j, ¬ Cover R i j := by
  constructor
  · intro h i j hcov
    exact absurd h (ne_of_gt (coverCount_pos_of_cover hcov))
  · intro h
    unfold coverCount
    rw [Finset.card_eq_zero]
    ext p
    simp [mem_coverPairs, h p.1 p.2]

/-- Hastings acceptance probability for adding the pair `(i, j)` to `R`,
with the counts bound to the actual addable/cover counts. -/
noncomputable def acceptAdd (R : α → α → Prop) (i j : α) : ℝ :=
  min 1 (Real.exp (β * (S (insertRel R i j) - S R)) *
    ((naCount R : ℝ) / (coverCount (insertRel R i j) : ℝ)))

/-- Hastings acceptance probability for removing the cover `(i, j)` from
`R`, with the counts bound to the actual cover/addable counts. -/
noncomputable def acceptRemove (R : α → α → Prop) (i j : α) : ℝ :=
  min 1 (Real.exp (β * (S (removeRel R i j) - S R)) *
    ((coverCount R : ℝ) / (naCount (removeRel R i j) : ℝ)))

theorem acceptAdd_nonneg (R : α → α → Prop) (i j : α) :
    0 ≤ acceptAdd S β R i j := by
  unfold acceptAdd
  positivity

theorem acceptRemove_nonneg (R : α → α → Prop) (i j : α) :
    0 ≤ acceptRemove S β R i j := by
  unfold acceptRemove
  positivity

theorem acceptAdd_le_one (R : α → α → Prop) (i j : α) :
    acceptAdd S β R i j ≤ 1 := min_le_left _ _

theorem acceptRemove_le_one (R : α → α → Prop) (i j : α) :
    acceptRemove S β R i j ≤ 1 := min_le_left _ _

/-- Total probability of moving from `x` to `y` by an accepted add move.
Zero when `naCount x = 0` (empty sum): the add branch then stays put. -/
noncomputable def addFlow (x y : PosetState α) : ℝ :=
  ∑ p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) *
    acceptAdd S β x.1 p.1 p.2 *
    (if insertRel x.1 p.1 p.2 = y.1 then 1 else 0)

/-- Total probability of moving from `x` to `y` by an accepted remove move.
Zero when `coverCount x = 0` (empty sum): the remove branch then stays
put. -/
noncomputable def removeFlow (x y : PosetState α) : ℝ :=
  ∑ p ∈ coverPairs x.1, (1 / 2) / (coverCount x.1 : ℝ) *
    acceptRemove S β x.1 p.1 p.2 *
    (if removeRel x.1 p.1 p.2 = y.1 then 1 else 0)

/-- Total accepted-move mass out of `x` (both branches). -/
noncomputable def acceptedMass (x : PosetState α) : ℝ :=
  (∑ p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) *
      acceptAdd S β x.1 p.1 p.2) +
    ∑ p ∈ coverPairs x.1, (1 / 2) / (coverCount x.1 : ℝ) *
      acceptRemove S β x.1 p.1 p.2

/-- The full transition kernel: accepted add flow + accepted remove flow +
rejection self-loop mass `1 - acceptedMass` on the diagonal.  The boundary
cases `na = 0` / `L = 0` are included: that branch contributes no flow and
its mass lands in the self-loop. -/
noncomputable def kernelP (x y : PosetState α) : ℝ :=
  addFlow S β x y + removeFlow S β x y +
    (if y = x then 1 - acceptedMass S β x else 0)

/-- The (unnormalised) target weight `π(R) = exp (β * S R)`. -/
noncomputable def weight (x : PosetState α) : ℝ := Real.exp (β * S x.1)

omit [Fintype α] in
theorem weight_pos (x : PosetState α) : 0 < weight S β x :=
  Real.exp_pos _

theorem addFlow_eq_zero_of_naCount_eq_zero {x y : PosetState α}
    (h : naCount x.1 = 0) : addFlow S β x y = 0 := by
  have : addablePairs x.1 = ∅ := by
    rw [← Finset.card_eq_zero]; exact h
  simp [addFlow, this]

theorem removeFlow_eq_zero_of_coverCount_eq_zero {x y : PosetState α}
    (h : coverCount x.1 = 0) : removeFlow S β x y = 0 := by
  have : coverPairs x.1 = ∅ := by
    rw [← Finset.card_eq_zero]; exact h
  simp [removeFlow, this]

theorem addFlow_nonneg (x y : PosetState α) : 0 ≤ addFlow S β x y := by
  apply Finset.sum_nonneg
  intro p _
  apply mul_nonneg (mul_nonneg (by positivity) (acceptAdd_nonneg S β _ _ _))
  split_ifs <;> norm_num

theorem removeFlow_nonneg (x y : PosetState α) :
    0 ≤ removeFlow S β x y := by
  apply Finset.sum_nonneg
  intro p _
  apply mul_nonneg (mul_nonneg (by positivity) (acceptRemove_nonneg S β _ _ _))
  split_ifs <;> norm_num

/-- Summing the add flow over all targets recovers the add-branch accepted
mass: each addable pair lands in exactly one target state. -/
theorem sum_addFlow (x : PosetState α) :
    ∑ y, addFlow S β x y =
      ∑ p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) *
        acceptAdd S β x.1 p.1 p.2 := by
  unfold addFlow
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro p hp
  rw [mem_addablePairs] at hp
  rw [← Finset.mul_sum]
  have h1 : ∑ y : PosetState α,
      (if insertRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) = 1 := by
    have hcong : ∀ y : PosetState α,
        (if insertRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) =
          if y = ⟨insertRel x.1 p.1 p.2, insertRel_poset x.2 hp⟩
            then 1 else 0 := by
      intro y
      by_cases h : y = ⟨insertRel x.1 p.1 p.2, insertRel_poset x.2 hp⟩
      · subst h; simp
      · have hne : insertRel x.1 p.1 p.2 ≠ y.1 :=
          fun he => h (Subtype.ext he.symm)
        simp [h, hne]
    rw [Finset.sum_congr rfl (fun y _ => hcong y)]
    simp
  rw [h1, mul_one]

/-- Summing the remove flow over all targets recovers the remove-branch
accepted mass. -/
theorem sum_removeFlow (x : PosetState α) :
    ∑ y, removeFlow S β x y =
      ∑ p ∈ coverPairs x.1, (1 / 2) / (coverCount x.1 : ℝ) *
        acceptRemove S β x.1 p.1 p.2 := by
  unfold removeFlow
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro p hp
  rw [mem_coverPairs] at hp
  rw [← Finset.mul_sum]
  have h1 : ∑ y : PosetState α,
      (if removeRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) = 1 := by
    have hcong : ∀ y : PosetState α,
        (if removeRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) =
          if y = ⟨removeRel x.1 p.1 p.2, removeRel_poset x.2 hp⟩
            then 1 else 0 := by
      intro y
      by_cases h : y = ⟨removeRel x.1 p.1 p.2, removeRel_poset x.2 hp⟩
      · subst h; simp
      · have hne : removeRel x.1 p.1 p.2 ≠ y.1 :=
          fun he => h (Subtype.ext he.symm)
        simp [h, hne]
    rw [Finset.sum_congr rfl (fun y _ => hcong y)]
    simp
  rw [h1, mul_one]

/-- Each branch contributes at most `1 / 2` accepted mass, including the
empty-branch boundary case. -/
theorem acceptedMass_le_one (x : PosetState α) :
    acceptedMass S β x ≤ 1 := by
  have hadd : (∑ p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) *
      acceptAdd S β x.1 p.1 p.2) ≤ 1 / 2 := by
    by_cases h : naCount x.1 = 0
    · have hempty : addablePairs x.1 = ∅ := by
        rw [← Finset.card_eq_zero]; exact h
      simp [hempty]
    · calc (∑ p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) *
            acceptAdd S β x.1 p.1 p.2)
          ≤ ∑ _p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) := by
            apply Finset.sum_le_sum
            intro p _
            exact mul_le_of_le_one_right (by positivity)
              (acceptAdd_le_one S β _ _ _)
        _ = 1 / 2 := by
            rw [Finset.sum_const, nsmul_eq_mul]
            have hc : ((addablePairs x.1).card : ℝ) ≠ 0 := by
              exact_mod_cast h
            unfold naCount
            field_simp [hc]
            ring
  have hrem : (∑ p ∈ coverPairs x.1, (1 / 2) / (coverCount x.1 : ℝ) *
      acceptRemove S β x.1 p.1 p.2) ≤ 1 / 2 := by
    by_cases h : coverCount x.1 = 0
    · have hempty : coverPairs x.1 = ∅ := by
        rw [← Finset.card_eq_zero]; exact h
      simp [hempty]
    · calc (∑ p ∈ coverPairs x.1, (1 / 2) / (coverCount x.1 : ℝ) *
            acceptRemove S β x.1 p.1 p.2)
          ≤ ∑ _p ∈ coverPairs x.1, (1 / 2) / (coverCount x.1 : ℝ) := by
            apply Finset.sum_le_sum
            intro p _
            exact mul_le_of_le_one_right (by positivity)
              (acceptRemove_le_one S β _ _ _)
        _ = 1 / 2 := by
            rw [Finset.sum_const, nsmul_eq_mul]
            have hc : ((coverPairs x.1).card : ℝ) ≠ 0 := by
              exact_mod_cast h
            unfold coverCount
            field_simp [hc]
            ring
  unfold acceptedMass
  linarith

theorem acceptedMass_nonneg (x : PosetState α) :
    0 ≤ acceptedMass S β x := by
  unfold acceptedMass
  apply add_nonneg <;> apply Finset.sum_nonneg <;> intro p _
  · exact mul_nonneg (by positivity) (acceptAdd_nonneg S β _ _ _)
  · exact mul_nonneg (by positivity) (acceptRemove_nonneg S β _ _ _)

/-- The kernel is entrywise nonnegative. -/
theorem kernelP_nonneg (x y : PosetState α) : 0 ≤ kernelP S β x y := by
  unfold kernelP
  apply add_nonneg (add_nonneg (addFlow_nonneg S β x y)
    (removeFlow_nonneg S β x y))
  split_ifs with h
  · have := acceptedMass_le_one S β x
    linarith
  · exact le_rfl

/-- The kernel is row-stochastic: every row sums to `1`, boundary cases
included. -/
theorem kernelP_row (x : PosetState α) : ∑ y, kernelP S β x y = 1 := by
  have hdiag : ∑ y : PosetState α,
      (if y = x then 1 - acceptedMass S β x else 0) =
      1 - acceptedMass S β x := by
    simp
  calc ∑ y, kernelP S β x y
      = (∑ y, addFlow S β x y) + (∑ y, removeFlow S β x y) +
          ∑ y, (if y = x then 1 - acceptedMass S β x else 0) := by
        simp only [kernelP, Finset.sum_add_distrib]
    _ = acceptedMass S β x + (1 - acceptedMass S β x) := by
        rw [sum_addFlow, sum_removeFlow, hdiag]
        unfold acceptedMass
        ring
    _ = 1 := by ring

/-- No add move stays in place, so the diagonal is exactly the rejection
mass. -/
theorem addFlow_self (x : PosetState α) : addFlow S β x x = 0 := by
  apply Finset.sum_eq_zero
  intro p hp
  rw [mem_addablePairs] at hp
  have hne : insertRel x.1 p.1 p.2 ≠ x.1 := by
    intro he
    apply hp.2.1
    rw [← he]
    exact Or.inr ⟨rfl, rfl⟩
  simp [hne]

theorem removeFlow_self (x : PosetState α) : removeFlow S β x x = 0 := by
  apply Finset.sum_eq_zero
  intro p hp
  rw [mem_coverPairs] at hp
  have hne : removeRel x.1 p.1 p.2 ≠ x.1 := by
    intro he
    have : removeRel x.1 p.1 p.2 p.1 p.2 := by rw [he]; exact hp.1
    exact this.2 ⟨rfl, rfl⟩
  simp [hne]

theorem kernelP_self (x : PosetState α) :
    kernelP S β x x = 1 - acceptedMass S β x := by
  unfold kernelP
  rw [addFlow_self, removeFlow_self]
  simp

/-- Detailed balance, add/remove cross terms: the `π`-weighted add flow
from `x` to `y` equals the `π`-weighted remove flow from `y` back to `x`.
The contributing pairs are literally the same finset, by structural
reversibility, and each term is `add_remove_detailed_balance` with the
counts bound to `naCount`/`coverCount`. -/
theorem addFlow_detailed_balance (x y : PosetState α) :
    weight S β x * addFlow S β x y =
      weight S β y * removeFlow S β y x := by
  classical
  have hset : (addablePairs x.1).filter
        (fun p => insertRel x.1 p.1 p.2 = y.1) =
      (coverPairs y.1).filter
        (fun p => removeRel y.1 p.1 p.2 = x.1) := by
    ext p
    simp only [Finset.mem_filter, mem_addablePairs, mem_coverPairs]
    constructor
    · rintro ⟨hadd, hins⟩
      refine ⟨?_, ?_⟩
      · rw [← hins]; exact addable_insert_cover x.2 hadd
      · rw [← hins]; exact remove_insert hadd.2.1
    · rintro ⟨hcov, hrem⟩
      refine ⟨?_, ?_⟩
      · rw [← hrem]; exact cover_remove_addable y.2 hcov
      · rw [← hrem]; exact insert_remove hcov.1
  have hterm : ∀ p ∈ (addablePairs x.1).filter
        (fun p => insertRel x.1 p.1 p.2 = y.1),
      weight S β x * ((1 / 2) / (naCount x.1 : ℝ) *
          acceptAdd S β x.1 p.1 p.2) =
        weight S β y * ((1 / 2) / (coverCount y.1 : ℝ) *
          acceptRemove S β y.1 p.1 p.2) := by
    intro p hp
    rw [Finset.mem_filter, mem_addablePairs] at hp
    obtain ⟨hadd, hins⟩ := hp
    have hcov : Cover y.1 p.1 p.2 := by
      rw [← hins]; exact addable_insert_cover x.2 hadd
    have hrem : removeRel y.1 p.1 p.2 = x.1 := by
      rw [← hins]; exact remove_insert hadd.2.1
    have h := add_remove_detailed_balance S β hadd (naCount x.1)
      (coverCount (insertRel x.1 p.1 p.2))
      (naCount_pos_of_addable hadd)
      (coverCount_pos_of_cover (addable_insert_cover x.2 hadd))
    unfold weight acceptAdd acceptRemove
    rw [hins] at h
    rw [hrem, hins]
    exact h
  unfold addFlow removeFlow
  rw [Finset.mul_sum, Finset.mul_sum]
  simp_rw [mul_ite, mul_one, mul_zero]
  rw [← Finset.sum_filter, ← Finset.sum_filter, hset]
  apply Finset.sum_congr rfl
  intro p hp
  rw [← hset] at hp
  have := hterm p hp
  by_cases h1 : insertRel x.1 p.1 p.2 = y.1 <;>
    by_cases h2 : removeRel y.1 p.1 p.2 = x.1 <;> simp [h1, h2] at this ⊢
  · -- both indicators are 1; `this` is the goal up to association
    linear_combination this
  · exfalso
    apply h2
    rw [← h1]
    exact remove_insert (mem_addablePairs.mp (Finset.mem_filter.mp hp).1).2.1
  · exfalso
    apply h1
    rw [← h2]
    exact insert_remove (mem_coverPairs.mp (Finset.mem_filter.mp (hset ▸ hp)).1).1
  · exact this

/-- Detailed balance, remove/add cross terms (the symmetric counterpart). -/
theorem removeFlow_detailed_balance (x y : PosetState α) :
    weight S β x * removeFlow S β x y =
      weight S β y * addFlow S β y x := by
  classical
  have hset : (coverPairs x.1).filter
        (fun p => removeRel x.1 p.1 p.2 = y.1) =
      (addablePairs y.1).filter
        (fun p => insertRel y.1 p.1 p.2 = x.1) := by
    ext p
    simp only [Finset.mem_filter, mem_addablePairs, mem_coverPairs]
    constructor
    · rintro ⟨hcov, hrem⟩
      refine ⟨?_, ?_⟩
      · rw [← hrem]; exact cover_remove_addable x.2 hcov
      · rw [← hrem]; exact insert_remove hcov.1
    · rintro ⟨hadd, hins⟩
      refine ⟨?_, ?_⟩
      · rw [← hins]; exact addable_insert_cover y.2 hadd
      · rw [← hins]; exact remove_insert hadd.2.1
  have hterm : ∀ p ∈ (coverPairs x.1).filter
        (fun p => removeRel x.1 p.1 p.2 = y.1),
      weight S β x * ((1 / 2) / (coverCount x.1 : ℝ) *
          acceptRemove S β x.1 p.1 p.2) =
        weight S β y * ((1 / 2) / (naCount y.1 : ℝ) *
          acceptAdd S β y.1 p.1 p.2) := by
    intro p hp
    rw [Finset.mem_filter, mem_coverPairs] at hp
    obtain ⟨hcov, hrem⟩ := hp
    have hadd : Addable y.1 p.1 p.2 := by
      rw [← hrem]; exact cover_remove_addable x.2 hcov
    have hins : insertRel y.1 p.1 p.2 = x.1 := by
      rw [← hrem]; exact insert_remove hcov.1
    have h2 := add_remove_detailed_balance S β hadd (naCount y.1)
      (coverCount (insertRel y.1 p.1 p.2))
      (naCount_pos_of_addable hadd)
      (coverCount_pos_of_cover (addable_insert_cover y.2 hadd))
    unfold weight acceptAdd acceptRemove
    rw [hins] at h2
    rw [hrem, hins]
    exact h2.symm
  unfold addFlow removeFlow
  rw [Finset.mul_sum, Finset.mul_sum]
  simp_rw [mul_ite, mul_one, mul_zero]
  rw [← Finset.sum_filter, ← Finset.sum_filter, hset]
  apply Finset.sum_congr rfl
  intro p hp
  rw [← hset] at hp
  have hthis := hterm p hp
  by_cases h1 : removeRel x.1 p.1 p.2 = y.1 <;>
    by_cases h2 : insertRel y.1 p.1 p.2 = x.1 <;> simp [h1, h2] at hthis ⊢
  · linear_combination hthis
  · exfalso
    apply h2
    rw [← h1]
    exact insert_remove (mem_coverPairs.mp (Finset.mem_filter.mp hp).1).1
  · exfalso
    apply h1
    rw [← h2]
    exact remove_insert (mem_addablePairs.mp (Finset.mem_filter.mp (hset ▸ hp)).1).2.1
  · exact hthis

/-- **Full-matrix detailed balance** for the implemented kernel:
`π x * P x y = π y * P y x` for all states `x y`, with `π ∝ exp (β S)`,
counts bound to the actual addable/cover counts, rejection self-loop and
the `na = 0` / `L = 0` boundary cases included. -/
theorem kernelP_detailed_balance (x y : PosetState α) :
    weight S β x * kernelP S β x y =
      weight S β y * kernelP S β y x := by
  by_cases hxy : y = x
  · subst hxy; rfl
  · have h1 := addFlow_detailed_balance S β x y
    have h2 := removeFlow_detailed_balance S β x y
    unfold kernelP
    simp [hxy, Ne.symm hxy]
    linear_combination h1 + h2

/-- **Stationarity, instantiated**: the unnormalised weight `exp (β S)` is
stationary for the implemented kernel. -/
theorem weight_stationary (y : PosetState α) :
    ∑ x, weight S β x * kernelP S β x y = weight S β y :=
  stationary_of_detailed_balance (weight S β) (kernelP S β)
    (kernelP_detailed_balance S β) (kernelP_row S β) y

/-- The normalised target distribution. -/
noncomputable def targetDist (x : PosetState α) : ℝ :=
  weight S β x / ∑ z, weight S β z

theorem targetDist_nonneg (x : PosetState α) :
    0 ≤ targetDist S β x := by
  unfold targetDist
  apply div_nonneg (weight_pos S β x).le
  exact Finset.sum_nonneg (fun z _ => (weight_pos S β z).le)

theorem sum_targetDist : ∑ x, targetDist S β x = 1 := by
  unfold targetDist
  rw [← Finset.sum_div]
  apply div_self
  apply ne_of_gt
  apply Finset.sum_pos (fun z _ => weight_pos S β z)
  exact ⟨⟨fun _ _ => False, by constructor <;> simp⟩, Finset.mem_univ _⟩

/-- **Stationarity of the normalised target distribution** for the
implemented kernel. -/
theorem targetDist_stationary (y : PosetState α) :
    ∑ x, targetDist S β x * kernelP S β x y = targetDist S β y := by
  calc ∑ x, targetDist S β x * kernelP S β x y
      = (∑ x, weight S β x * kernelP S β x y) /
          ∑ z, weight S β z := by
        rw [Finset.sum_div]
        apply Finset.sum_congr rfl
        intro x _
        unfold targetDist
        ring
    _ = weight S β y / ∑ z, weight S β z := by
        rw [weight_stationary]
    _ = targetDist S β y := rfl

/-- Every move-graph edge has strictly positive transition probability:
combined with `connected`, the kernel is irreducible on finite posets. -/
theorem kernelP_pos_of_adj {x y : PosetState α} (h : Adj x.1 y.1) :
    0 < kernelP S β x y := by
  obtain ⟨i, j, (⟨hadd, hins⟩ | ⟨hcov, hrem⟩)⟩ := h
  · have hne : y ≠ x := by
      intro he
      apply hadd.2.1
      have : y.1 = x.1 := by rw [he]
      rw [hins] at this
      rw [← this]
      exact Or.inr ⟨rfl, rfl⟩
    have hflow : 0 < addFlow S β x y := by
      unfold addFlow
      apply Finset.sum_pos'
      · intro p _
        apply mul_nonneg (mul_nonneg (by positivity)
          (acceptAdd_nonneg S β _ _ _))
        split_ifs <;> norm_num
      · refine ⟨(i, j), mem_addablePairs.mpr hadd, ?_⟩
        have hpos1 : (0 : ℝ) < (1 / 2) / (naCount x.1 : ℝ) := by
          apply div_pos (by norm_num)
          exact_mod_cast naCount_pos_of_addable hadd
        have hpos2 : 0 < acceptAdd S β x.1 i j := by
          unfold acceptAdd
          apply lt_min (by norm_num)
          apply mul_pos (Real.exp_pos _)
          apply div_pos
          · exact_mod_cast naCount_pos_of_addable hadd
          · exact_mod_cast coverCount_pos_of_cover
              (addable_insert_cover x.2 hadd)
        have hind : (if insertRel x.1 i j = y.1 then (1 : ℝ) else 0) = 1 := by
          simp [hins]
        rw [hind]
        positivity
    unfold kernelP
    simp [hne]
    have := removeFlow_nonneg S β x y
    linarith
  · have hne : y ≠ x := by
      intro he
      have h1 : y.1 = x.1 := by rw [he]
      rw [hrem] at h1
      have h2 : removeRel x.1 i j i j := by rw [h1]; exact hcov.1
      exact h2.2 ⟨rfl, rfl⟩
    have hflow : 0 < removeFlow S β x y := by
      unfold removeFlow
      apply Finset.sum_pos'
      · intro p _
        apply mul_nonneg (mul_nonneg (by positivity)
          (acceptRemove_nonneg S β _ _ _))
        split_ifs <;> norm_num
      · refine ⟨(i, j), mem_coverPairs.mpr hcov, ?_⟩
        have hpos1 : (0 : ℝ) < (1 / 2) / (coverCount x.1 : ℝ) := by
          apply div_pos (by norm_num)
          exact_mod_cast coverCount_pos_of_cover hcov
        have hpos2 : 0 < acceptRemove S β x.1 i j := by
          unfold acceptRemove
          apply lt_min (by norm_num)
          apply mul_pos (Real.exp_pos _)
          apply div_pos
          · exact_mod_cast coverCount_pos_of_cover hcov
          · exact_mod_cast naCount_pos_of_addable
              (cover_remove_addable x.2 hcov)
        have hind : (if removeRel x.1 i j = y.1 then (1 : ℝ) else 0) = 1 := by
          simp [hrem]
        rw [hind]
        positivity
    unfold kernelP
    simp [hne]
    have := addFlow_nonneg S β x y
    linarith

end FullKernel

/-! ## Aperiodicity witness

An irreducible finite chain is aperiodic as soon as one state has a
positive self-loop probability (its return-time set then contains `1`).
Here every state with no covers -- in particular the empty poset -- has
self-loop probability at least `1 / 2`: the remove branch is empty, so
its whole fair-coin mass `1 / 2` stays put, and the add branch accepts
with mass at most `1 / 2`. -/

/-- Generic branch-mass bound used for the aperiodicity witnesses and
the naturally labelled kernel below. -/
theorem branch_mass_le_half {ι : Type*} (t : Finset ι) (c : ℕ)
    (hc : t.card = c) (a : ι → ℝ) (ha : ∀ p ∈ t, a p ≤ 1) :
    (∑ p ∈ t, (1 / 2) / (c : ℝ) * a p) ≤ 1 / 2 := by
  by_cases h : c = 0
  · have hempty : t = ∅ := by
      rw [← Finset.card_eq_zero, hc, h]
    simp [hempty]
  · calc (∑ p ∈ t, (1 / 2) / (c : ℝ) * a p)
        ≤ ∑ _p ∈ t, (1 / 2) / (c : ℝ) := by
          apply Finset.sum_le_sum
          intro p hp
          exact mul_le_of_le_one_right (by positivity) (ha p hp)
      _ = 1 / 2 := by
          rw [Finset.sum_const, nsmul_eq_mul, hc]
          have hc' : (c : ℝ) ≠ 0 := by exact_mod_cast h
          field_simp [hc']
          ring

section Aperiodicity
variable [Fintype α] (S : (α → α → Prop) → ℝ) (β : ℝ)

/-- Every cover-free state (e.g. the empty poset) has self-loop
probability at least `1 / 2`. -/
theorem kernelP_self_ge_half_of_coverCount_eq_zero {x : PosetState α}
    (h : coverCount x.1 = 0) : 1 / 2 ≤ kernelP S β x x := by
  rw [kernelP_self]
  have hempty : coverPairs x.1 = ∅ := by
    rw [← Finset.card_eq_zero]; exact h
  have hadd : (∑ p ∈ addablePairs x.1, (1 / 2) / (naCount x.1 : ℝ) *
      acceptAdd S β x.1 p.1 p.2) ≤ 1 / 2 :=
    branch_mass_le_half _ _ rfl _ (fun p _ => acceptAdd_le_one S β _ _ _)
  unfold acceptedMass
  simp [hempty]
  linarith

/-- Aperiodicity witness for `kernelP`: the empty poset has a positive
self-loop.  Together with irreducibility (`connected` +
`kernelP_pos_of_adj`) this gives aperiodicity of the chain. -/
theorem kernelP_aperiodic_witness :
    ∃ x : PosetState α, 0 < kernelP S β x x := by
  refine ⟨⟨fun _ _ => False, by constructor <;> simp⟩, ?_⟩
  have hcov : coverCount (fun _ _ => False : α → α → Prop) = 0 := by
    rw [coverCount_eq_zero_iff]
    intro i j h
    exact h.1
  have := kernelP_self_ge_half_of_coverCount_eq_zero (x := ⟨fun _ _ => False, by constructor <;> simp⟩) S β hcov
  linarith

end Aperiodicity

/-! ## The naturally labelled kernel (`Fin N`, pairs counted with `i < j`)

The production C implementation works under a natural labelling: states
are posets `R` on `Fin N` with `R i j → i < j`, and addable pairs are
counted only for `i < j`.  This section formalises that exact counting
convention -- state space, counts, complete transition matrix,
detailed balance, stationarity, connectivity, positivity on edges and
an aperiodicity witness -- mirroring the ordered-pair kernel above. -/

/-- Naturally labelled posets on `Fin N`: `R i j → i < j`. -/
abbrev NatPosetState (N : ℕ) :=
  {R : Fin N → Fin N → Prop // IsPoset R ∧ ∀ i j, R i j → i < j}

noncomputable instance (N : ℕ) : Fintype (NatPosetState N) := by
  classical
  exact Subtype.fintype _

noncomputable instance (N : ℕ) : DecidableEq (NatPosetState N) :=
  Classical.decEq _

section NaturalLabelling
variable {N : ℕ} (S : (Fin N → Fin N → Prop) → ℝ) (β : ℝ)

/-- Inserting an addable pair with `i < j` into a naturally labelled
poset stays naturally labelled. -/
theorem insertRel_nat {R : Fin N → Fin N → Prop} {i j : Fin N}
    (hR : IsPoset R) (hnat : ∀ a b, R a b → a < b)
    (hadd : Addable R i j) (hij : i < j) :
    IsPoset (insertRel R i j) ∧ ∀ a b, insertRel R i j a b → a < b := by
  refine ⟨insertRel_poset hR hadd, ?_⟩
  intro a b hab
  rcases hab with hab | ⟨rfl, rfl⟩
  · exact hnat a b hab
  · exact hij

/-- Deleting a relation from a naturally labelled poset stays
naturally labelled. -/
theorem removeRel_nat {R : Fin N → Fin N → Prop} {i j : Fin N}
    (hR : IsPoset R) (hnat : ∀ a b, R a b → a < b)
    (hcov : Cover R i j) :
    IsPoset (removeRel R i j) ∧ ∀ a b, removeRel R i j a b → a < b :=
  ⟨removeRel_poset hR hcov, fun a b hab => hnat a b hab.1⟩

open Classical in
/-- Addable pairs counted with `i < j` (the C convention). -/
noncomputable def natAddablePairs (R : Fin N → Fin N → Prop) :
    Finset (Fin N × Fin N) :=
  Finset.univ.filter (fun p => Addable R p.1 p.2 ∧ p.1 < p.2)

open Classical in
/-- Cover pairs counted with `i < j` (automatic under a natural
labelling, kept explicit to match the implementation). -/
noncomputable def natCoverPairs (R : Fin N → Fin N → Prop) :
    Finset (Fin N × Fin N) :=
  Finset.univ.filter (fun p => Cover R p.1 p.2 ∧ p.1 < p.2)

theorem mem_natAddablePairs {R : Fin N → Fin N → Prop} {p : Fin N × Fin N} :
    p ∈ natAddablePairs R ↔ Addable R p.1 p.2 ∧ p.1 < p.2 := by
  simp [natAddablePairs]

theorem mem_natCoverPairs {R : Fin N → Fin N → Prop} {p : Fin N × Fin N} :
    p ∈ natCoverPairs R ↔ Cover R p.1 p.2 ∧ p.1 < p.2 := by
  simp [natCoverPairs]

/-- `na` under the natural-labelling convention. -/
noncomputable def naCountNat (R : Fin N → Fin N → Prop) : ℕ :=
  (natAddablePairs R).card

/-- `L` under the natural-labelling convention. -/
noncomputable def coverCountNat (R : Fin N → Fin N → Prop) : ℕ :=
  (natCoverPairs R).card

theorem naCountNat_pos_of_addable {R : Fin N → Fin N → Prop} {i j : Fin N}
    (h : Addable R i j) (hij : i < j) : 0 < naCountNat R :=
  Finset.card_pos.mpr ⟨(i, j), mem_natAddablePairs.mpr ⟨h, hij⟩⟩

theorem coverCountNat_pos_of_cover {R : Fin N → Fin N → Prop} {i j : Fin N}
    (h : Cover R i j) (hij : i < j) : 0 < coverCountNat R :=
  Finset.card_pos.mpr ⟨(i, j), mem_natCoverPairs.mpr ⟨h, hij⟩⟩

theorem naCountNat_eq_zero_iff {R : Fin N → Fin N → Prop} :
    naCountNat R = 0 ↔ ∀ i j, i < j → ¬ Addable R i j := by
  constructor
  · intro h i j hij hadd
    exact absurd h (ne_of_gt (naCountNat_pos_of_addable hadd hij))
  · intro h
    unfold naCountNat
    rw [Finset.card_eq_zero]
    ext p
    simp only [mem_natAddablePairs, Finset.not_mem_empty, iff_false]
    rintro ⟨hadd, hij⟩
    exact h p.1 p.2 hij hadd

theorem coverCountNat_eq_zero_iff {R : Fin N → Fin N → Prop} :
    coverCountNat R = 0 ↔ ∀ i j, i < j → ¬ Cover R i j := by
  constructor
  · intro h i j hij hcov
    exact absurd h (ne_of_gt (coverCountNat_pos_of_cover hcov hij))
  · intro h
    unfold coverCountNat
    rw [Finset.card_eq_zero]
    ext p
    simp only [mem_natCoverPairs, Finset.not_mem_empty, iff_false]
    rintro ⟨hcov, hij⟩
    exact h p.1 p.2 hij hcov

/-- Hastings acceptance for an add under natural labelling. -/
noncomputable def acceptAddNat (R : Fin N → Fin N → Prop) (i j : Fin N) : ℝ :=
  min 1 (Real.exp (β * (S (insertRel R i j) - S R)) *
    ((naCountNat R : ℝ) / (coverCountNat (insertRel R i j) : ℝ)))

/-- Hastings acceptance for a removal under natural labelling. -/
noncomputable def acceptRemoveNat (R : Fin N → Fin N → Prop)
    (i j : Fin N) : ℝ :=
  min 1 (Real.exp (β * (S (removeRel R i j) - S R)) *
    ((coverCountNat R : ℝ) / (naCountNat (removeRel R i j) : ℝ)))

theorem acceptAddNat_nonneg (R : Fin N → Fin N → Prop) (i j : Fin N) :
    0 ≤ acceptAddNat S β R i j := by
  unfold acceptAddNat
  positivity

theorem acceptRemoveNat_nonneg (R : Fin N → Fin N → Prop) (i j : Fin N) :
    0 ≤ acceptRemoveNat S β R i j := by
  unfold acceptRemoveNat
  positivity

theorem acceptAddNat_le_one (R : Fin N → Fin N → Prop) (i j : Fin N) :
    acceptAddNat S β R i j ≤ 1 := min_le_left _ _

theorem acceptRemoveNat_le_one (R : Fin N → Fin N → Prop) (i j : Fin N) :
    acceptRemoveNat S β R i j ≤ 1 := min_le_left _ _

/-- Accepted add flow, naturally labelled kernel. -/
noncomputable def addFlowNat (x y : NatPosetState N) : ℝ :=
  ∑ p ∈ natAddablePairs x.1, (1 / 2) / (naCountNat x.1 : ℝ) *
    acceptAddNat S β x.1 p.1 p.2 *
    (if insertRel x.1 p.1 p.2 = y.1 then 1 else 0)

/-- Accepted remove flow, naturally labelled kernel. -/
noncomputable def removeFlowNat (x y : NatPosetState N) : ℝ :=
  ∑ p ∈ natCoverPairs x.1, (1 / 2) / (coverCountNat x.1 : ℝ) *
    acceptRemoveNat S β x.1 p.1 p.2 *
    (if removeRel x.1 p.1 p.2 = y.1 then 1 else 0)

/-- Total accepted-move mass, naturally labelled kernel. -/
noncomputable def acceptedMassNat (x : NatPosetState N) : ℝ :=
  (∑ p ∈ natAddablePairs x.1, (1 / 2) / (naCountNat x.1 : ℝ) *
      acceptAddNat S β x.1 p.1 p.2) +
    ∑ p ∈ natCoverPairs x.1, (1 / 2) / (coverCountNat x.1 : ℝ) *
      acceptRemoveNat S β x.1 p.1 p.2

/-- The complete naturally labelled transition kernel, with rejection
self-loop and empty-branch boundaries, as implemented in C. -/
noncomputable def kernelNatP (x y : NatPosetState N) : ℝ :=
  addFlowNat S β x y + removeFlowNat S β x y +
    (if y = x then 1 - acceptedMassNat S β x else 0)

/-- Unnormalised target weight, naturally labelled kernel. -/
noncomputable def weightNat (x : NatPosetState N) : ℝ :=
  Real.exp (β * S x.1)

theorem weightNat_pos (x : NatPosetState N) : 0 < weightNat S β x :=
  Real.exp_pos _

theorem addFlowNat_eq_zero_of_naCountNat_eq_zero {x y : NatPosetState N}
    (h : naCountNat x.1 = 0) : addFlowNat S β x y = 0 := by
  have : natAddablePairs x.1 = ∅ := by
    rw [← Finset.card_eq_zero]; exact h
  simp [addFlowNat, this]

theorem removeFlowNat_eq_zero_of_coverCountNat_eq_zero
    {x y : NatPosetState N} (h : coverCountNat x.1 = 0) :
    removeFlowNat S β x y = 0 := by
  have : natCoverPairs x.1 = ∅ := by
    rw [← Finset.card_eq_zero]; exact h
  simp [removeFlowNat, this]

theorem addFlowNat_nonneg (x y : NatPosetState N) :
    0 ≤ addFlowNat S β x y := by
  apply Finset.sum_nonneg
  intro p _
  apply mul_nonneg (mul_nonneg (by positivity)
    (acceptAddNat_nonneg S β _ _ _))
  split_ifs <;> norm_num

theorem removeFlowNat_nonneg (x y : NatPosetState N) :
    0 ≤ removeFlowNat S β x y := by
  apply Finset.sum_nonneg
  intro p _
  apply mul_nonneg (mul_nonneg (by positivity)
    (acceptRemoveNat_nonneg S β _ _ _))
  split_ifs <;> norm_num

theorem sum_addFlowNat (x : NatPosetState N) :
    ∑ y, addFlowNat S β x y =
      ∑ p ∈ natAddablePairs x.1, (1 / 2) / (naCountNat x.1 : ℝ) *
        acceptAddNat S β x.1 p.1 p.2 := by
  unfold addFlowNat
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro p hp
  rw [mem_natAddablePairs] at hp
  rw [← Finset.mul_sum]
  have h1 : ∑ y : NatPosetState N,
      (if insertRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) = 1 := by
    have hcong : ∀ y : NatPosetState N,
        (if insertRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) =
          if y = ⟨insertRel x.1 p.1 p.2,
              insertRel_nat x.2.1 x.2.2 hp.1 hp.2⟩ then 1 else 0 := by
      intro y
      by_cases h : y = ⟨insertRel x.1 p.1 p.2,
          insertRel_nat x.2.1 x.2.2 hp.1 hp.2⟩
      · subst h; simp
      · have hne : insertRel x.1 p.1 p.2 ≠ y.1 :=
          fun he => h (Subtype.ext he.symm)
        simp [h, hne]
    rw [Finset.sum_congr rfl (fun y _ => hcong y)]
    simp
  rw [h1, mul_one]

theorem sum_removeFlowNat (x : NatPosetState N) :
    ∑ y, removeFlowNat S β x y =
      ∑ p ∈ natCoverPairs x.1, (1 / 2) / (coverCountNat x.1 : ℝ) *
        acceptRemoveNat S β x.1 p.1 p.2 := by
  unfold removeFlowNat
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro p hp
  rw [mem_natCoverPairs] at hp
  rw [← Finset.mul_sum]
  have h1 : ∑ y : NatPosetState N,
      (if removeRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) = 1 := by
    have hcong : ∀ y : NatPosetState N,
        (if removeRel x.1 p.1 p.2 = y.1 then (1 : ℝ) else 0) =
          if y = ⟨removeRel x.1 p.1 p.2,
              removeRel_nat x.2.1 x.2.2 hp.1⟩ then 1 else 0 := by
      intro y
      by_cases h : y = ⟨removeRel x.1 p.1 p.2,
          removeRel_nat x.2.1 x.2.2 hp.1⟩
      · subst h; simp
      · have hne : removeRel x.1 p.1 p.2 ≠ y.1 :=
          fun he => h (Subtype.ext he.symm)
        simp [h, hne]
    rw [Finset.sum_congr rfl (fun y _ => hcong y)]
    simp
  rw [h1, mul_one]

theorem acceptedMassNat_le_one (x : NatPosetState N) :
    acceptedMassNat S β x ≤ 1 := by
  have hadd := branch_mass_le_half (natAddablePairs x.1) (naCountNat x.1)
    rfl (fun p => acceptAddNat S β x.1 p.1 p.2)
    (fun p _ => acceptAddNat_le_one S β _ _ _)
  have hrem := branch_mass_le_half (natCoverPairs x.1) (coverCountNat x.1)
    rfl (fun p => acceptRemoveNat S β x.1 p.1 p.2)
    (fun p _ => acceptRemoveNat_le_one S β _ _ _)
  unfold acceptedMassNat
  linarith

theorem acceptedMassNat_nonneg (x : NatPosetState N) :
    0 ≤ acceptedMassNat S β x := by
  unfold acceptedMassNat
  apply add_nonneg <;> apply Finset.sum_nonneg <;> intro p _
  · exact mul_nonneg (by positivity) (acceptAddNat_nonneg S β _ _ _)
  · exact mul_nonneg (by positivity) (acceptRemoveNat_nonneg S β _ _ _)

theorem kernelNatP_nonneg (x y : NatPosetState N) :
    0 ≤ kernelNatP S β x y := by
  unfold kernelNatP
  apply add_nonneg (add_nonneg (addFlowNat_nonneg S β x y)
    (removeFlowNat_nonneg S β x y))
  split_ifs with h
  · have := acceptedMassNat_le_one S β x
    linarith
  · exact le_rfl

theorem kernelNatP_row (x : NatPosetState N) :
    ∑ y, kernelNatP S β x y = 1 := by
  have hdiag : ∑ y : NatPosetState N,
      (if y = x then 1 - acceptedMassNat S β x else 0) =
      1 - acceptedMassNat S β x := by
    simp
  calc ∑ y, kernelNatP S β x y
      = (∑ y, addFlowNat S β x y) + (∑ y, removeFlowNat S β x y) +
          ∑ y, (if y = x then 1 - acceptedMassNat S β x else 0) := by
        simp only [kernelNatP, Finset.sum_add_distrib]
    _ = acceptedMassNat S β x + (1 - acceptedMassNat S β x) := by
        rw [sum_addFlowNat, sum_removeFlowNat, hdiag]
        unfold acceptedMassNat
        ring
    _ = 1 := by ring

theorem addFlowNat_self (x : NatPosetState N) :
    addFlowNat S β x x = 0 := by
  apply Finset.sum_eq_zero
  intro p hp
  rw [mem_natAddablePairs] at hp
  have hne : insertRel x.1 p.1 p.2 ≠ x.1 := by
    intro he
    apply hp.1.2.1
    rw [← he]
    exact Or.inr ⟨rfl, rfl⟩
  simp [hne]

theorem removeFlowNat_self (x : NatPosetState N) :
    removeFlowNat S β x x = 0 := by
  apply Finset.sum_eq_zero
  intro p hp
  rw [mem_natCoverPairs] at hp
  have hne : removeRel x.1 p.1 p.2 ≠ x.1 := by
    intro he
    have : removeRel x.1 p.1 p.2 p.1 p.2 := by rw [he]; exact hp.1.1
    exact this.2 ⟨rfl, rfl⟩
  simp [hne]

theorem kernelNatP_self (x : NatPosetState N) :
    kernelNatP S β x x = 1 - acceptedMassNat S β x := by
  unfold kernelNatP
  rw [addFlowNat_self, removeFlowNat_self]
  simp

/-- Detailed balance, add/remove cross terms, natural labelling.  The
contributing pairs are the same finset: an addable pair with `i < j`
becomes a cover with `i < j`, and conversely. -/
theorem addFlowNat_detailed_balance (x y : NatPosetState N) :
    weightNat S β x * addFlowNat S β x y =
      weightNat S β y * removeFlowNat S β y x := by
  classical
  have hset : (natAddablePairs x.1).filter
        (fun p => insertRel x.1 p.1 p.2 = y.1) =
      (natCoverPairs y.1).filter
        (fun p => removeRel y.1 p.1 p.2 = x.1) := by
    ext p
    simp only [Finset.mem_filter, mem_natAddablePairs, mem_natCoverPairs]
    constructor
    · rintro ⟨⟨hadd, hij⟩, hins⟩
      refine ⟨⟨?_, hij⟩, ?_⟩
      · rw [← hins]; exact addable_insert_cover x.2.1 hadd
      · rw [← hins]; exact remove_insert hadd.2.1
    · rintro ⟨⟨hcov, hij⟩, hrem⟩
      refine ⟨⟨?_, hij⟩, ?_⟩
      · rw [← hrem]; exact cover_remove_addable y.2.1 hcov
      · rw [← hrem]; exact insert_remove hcov.1
  have hterm : ∀ p ∈ (natAddablePairs x.1).filter
        (fun p => insertRel x.1 p.1 p.2 = y.1),
      weightNat S β x * ((1 / 2) / (naCountNat x.1 : ℝ) *
          acceptAddNat S β x.1 p.1 p.2) =
        weightNat S β y * ((1 / 2) / (coverCountNat y.1 : ℝ) *
          acceptRemoveNat S β y.1 p.1 p.2) := by
    intro p hp
    rw [Finset.mem_filter, mem_natAddablePairs] at hp
    obtain ⟨⟨hadd, hij⟩, hins⟩ := hp
    have hcov : Cover y.1 p.1 p.2 := by
      rw [← hins]; exact addable_insert_cover x.2.1 hadd
    have hrem : removeRel y.1 p.1 p.2 = x.1 := by
      rw [← hins]; exact remove_insert hadd.2.1
    have h := add_remove_detailed_balance S β hadd (naCountNat x.1)
      (coverCountNat (insertRel x.1 p.1 p.2))
      (naCountNat_pos_of_addable hadd hij)
      (coverCountNat_pos_of_cover
        (addable_insert_cover x.2.1 hadd) hij)
    unfold weightNat acceptAddNat acceptRemoveNat
    rw [hins] at h
    rw [hrem, hins]
    exact h
  unfold addFlowNat removeFlowNat
  rw [Finset.mul_sum, Finset.mul_sum]
  simp_rw [mul_ite, mul_one, mul_zero]
  rw [← Finset.sum_filter, ← Finset.sum_filter, hset]
  apply Finset.sum_congr rfl
  intro p hp
  rw [← hset] at hp
  have hthis := hterm p hp
  by_cases h1 : insertRel x.1 p.1 p.2 = y.1 <;>
    by_cases h2 : removeRel y.1 p.1 p.2 = x.1 <;> simp [h1, h2] at hthis ⊢
  · linear_combination hthis
  · exfalso
    apply h2
    rw [← h1]
    exact remove_insert
      (mem_natAddablePairs.mp (Finset.mem_filter.mp hp).1).1.2.1
  · exfalso
    apply h1
    rw [← h2]
    exact insert_remove
      (mem_natCoverPairs.mp (Finset.mem_filter.mp (hset ▸ hp)).1).1.1
  · exact hthis

/-- Detailed balance, remove/add cross terms, natural labelling. -/
theorem removeFlowNat_detailed_balance (x y : NatPosetState N) :
    weightNat S β x * removeFlowNat S β x y =
      weightNat S β y * addFlowNat S β y x := by
  classical
  have hset : (natCoverPairs x.1).filter
        (fun p => removeRel x.1 p.1 p.2 = y.1) =
      (natAddablePairs y.1).filter
        (fun p => insertRel y.1 p.1 p.2 = x.1) := by
    ext p
    simp only [Finset.mem_filter, mem_natAddablePairs, mem_natCoverPairs]
    constructor
    · rintro ⟨⟨hcov, hij⟩, hrem⟩
      refine ⟨⟨?_, hij⟩, ?_⟩
      · rw [← hrem]; exact cover_remove_addable x.2.1 hcov
      · rw [← hrem]; exact insert_remove hcov.1
    · rintro ⟨⟨hadd, hij⟩, hins⟩
      refine ⟨⟨?_, hij⟩, ?_⟩
      · rw [← hins]; exact addable_insert_cover y.2.1 hadd
      · rw [← hins]; exact remove_insert hadd.2.1
  have hterm : ∀ p ∈ (natCoverPairs x.1).filter
        (fun p => removeRel x.1 p.1 p.2 = y.1),
      weightNat S β x * ((1 / 2) / (coverCountNat x.1 : ℝ) *
          acceptRemoveNat S β x.1 p.1 p.2) =
        weightNat S β y * ((1 / 2) / (naCountNat y.1 : ℝ) *
          acceptAddNat S β y.1 p.1 p.2) := by
    intro p hp
    rw [Finset.mem_filter, mem_natCoverPairs] at hp
    obtain ⟨⟨hcov, hij⟩, hrem⟩ := hp
    have hadd : Addable y.1 p.1 p.2 := by
      rw [← hrem]; exact cover_remove_addable x.2.1 hcov
    have hins : insertRel y.1 p.1 p.2 = x.1 := by
      rw [← hrem]; exact insert_remove hcov.1
    have h2 := add_remove_detailed_balance S β hadd (naCountNat y.1)
      (coverCountNat (insertRel y.1 p.1 p.2))
      (naCountNat_pos_of_addable hadd hij)
      (coverCountNat_pos_of_cover
        (addable_insert_cover y.2.1 hadd) hij)
    unfold weightNat acceptAddNat acceptRemoveNat
    rw [hins] at h2
    rw [hrem, hins]
    exact h2.symm
  unfold addFlowNat removeFlowNat
  rw [Finset.mul_sum, Finset.mul_sum]
  simp_rw [mul_ite, mul_one, mul_zero]
  rw [← Finset.sum_filter, ← Finset.sum_filter, hset]
  apply Finset.sum_congr rfl
  intro p hp
  rw [← hset] at hp
  have hthis := hterm p hp
  by_cases h1 : removeRel x.1 p.1 p.2 = y.1 <;>
    by_cases h2 : insertRel y.1 p.1 p.2 = x.1 <;> simp [h1, h2] at hthis ⊢
  · linear_combination hthis
  · exfalso
    apply h2
    rw [← h1]
    exact insert_remove
      (mem_natCoverPairs.mp (Finset.mem_filter.mp hp).1).1.1
  · exfalso
    apply h1
    rw [← h2]
    exact remove_insert
      (mem_natAddablePairs.mp (Finset.mem_filter.mp (hset ▸ hp)).1).1.2.1
  · exact hthis

/-- **Full-matrix detailed balance for the naturally labelled kernel**
(the counting convention of the production C code). -/
theorem kernelNatP_detailed_balance (x y : NatPosetState N) :
    weightNat S β x * kernelNatP S β x y =
      weightNat S β y * kernelNatP S β y x := by
  by_cases hxy : y = x
  · subst hxy; rfl
  · have h1 := addFlowNat_detailed_balance S β x y
    have h2 := removeFlowNat_detailed_balance S β x y
    unfold kernelNatP
    simp [hxy, Ne.symm hxy]
    linear_combination h1 + h2

theorem weightNat_stationary (y : NatPosetState N) :
    ∑ x, weightNat S β x * kernelNatP S β x y = weightNat S β y :=
  stationary_of_detailed_balance (weightNat S β) (kernelNatP S β)
    (kernelNatP_detailed_balance S β) (kernelNatP_row S β) y

/-- Normalised target, naturally labelled kernel. -/
noncomputable def targetDistNat (x : NatPosetState N) : ℝ :=
  weightNat S β x / ∑ z, weightNat S β z

theorem targetDistNat_nonneg (x : NatPosetState N) :
    0 ≤ targetDistNat S β x := by
  unfold targetDistNat
  apply div_nonneg (weightNat_pos S β x).le
  exact Finset.sum_nonneg (fun z _ => (weightNat_pos S β z).le)

theorem sum_targetDistNat : ∑ x, targetDistNat S β x = 1 := by
  unfold targetDistNat
  rw [← Finset.sum_div]
  apply div_self
  apply ne_of_gt
  apply Finset.sum_pos (fun z _ => weightNat_pos S β z)
  exact ⟨⟨fun _ _ => False, ⟨by constructor <;> simp, fun i j h => h.elim⟩⟩, Finset.mem_univ _⟩

theorem targetDistNat_stationary (y : NatPosetState N) :
    ∑ x, targetDistNat S β x * kernelNatP S β x y =
      targetDistNat S β y := by
  calc ∑ x, targetDistNat S β x * kernelNatP S β x y
      = (∑ x, weightNat S β x * kernelNatP S β x y) /
          ∑ z, weightNat S β z := by
        rw [Finset.sum_div]
        apply Finset.sum_congr rfl
        intro x _
        unfold targetDistNat
        ring
    _ = weightNat S β y / ∑ z, weightNat S β z := by
        rw [weightNat_stationary]
    _ = targetDistNat S β y := rfl

/-- One step of the naturally labelled move graph (`i < j` moves only). -/
def AdjNat (R T : Fin N → Fin N → Prop) : Prop :=
  ∃ i j, i < j ∧ ((Addable R i j ∧ T = insertRel R i j) ∨
    (Cover R i j ∧ T = removeRel R i j))

/-- Reachability in the naturally labelled move graph. -/
inductive ReachNat :
    (Fin N → Fin N → Prop) → (Fin N → Fin N → Prop) → Prop where
  | refl (R : Fin N → Fin N → Prop) : ReachNat R R
  | step {R T U : Fin N → Fin N → Prop} :
      AdjNat R T → ReachNat T U → ReachNat R U

theorem ReachNat.trans {R T U : Fin N → Fin N → Prop}
    (h1 : ReachNat R T) (h2 : ReachNat T U) : ReachNat R U := by
  induction h1 with
  | refl => exact h2
  | step hadj _ ih => exact ReachNat.step hadj (ih h2)

theorem AdjNat.symm {R T : Fin N → Fin N → Prop} (hR : IsPoset R)
    (h : AdjNat R T) : AdjNat T R := by
  obtain ⟨i, j, hij, (⟨hadd, rfl⟩ | ⟨hcov, rfl⟩)⟩ := h
  · exact ⟨i, j, hij, Or.inr ⟨addable_insert_cover hR hadd,
      (remove_insert hadd.2.1).symm⟩⟩
  · exact ⟨i, j, hij, Or.inl ⟨cover_remove_addable hR hcov,
      (insert_remove hcov.1).symm⟩⟩

theorem AdjNat.poset_nat {R T : Fin N → Fin N → Prop}
    (hR : IsPoset R) (hnat : ∀ a b, R a b → a < b) (h : AdjNat R T) :
    IsPoset T ∧ ∀ a b, T a b → a < b := by
  obtain ⟨i, j, hij, (⟨hadd, rfl⟩ | ⟨hcov, rfl⟩)⟩ := h
  · exact insertRel_nat hR hnat hadd hij
  · exact removeRel_nat hR hnat hcov

theorem ReachNat.symm {R T : Fin N → Fin N → Prop}
    (hR : IsPoset R) (hnat : ∀ a b, R a b → a < b)
    (h : ReachNat R T) : ReachNat T R := by
  induction h with
  | refl R => exact ReachNat.refl R
  | @step R T U hadj hreach ih =>
    obtain ⟨hT, hnatT⟩ := AdjNat.poset_nat hR hnat hadj
    exact ReachNat.trans (ih hT hnatT)
      (ReachNat.step (AdjNat.symm hR hadj) (ReachNat.refl _))

/-- Every naturally labelled poset reaches the empty poset by deleting
covers (each cover automatically has `i < j`). -/
theorem reachable_empty_nat (R : Fin N → Fin N → Prop) (hR : IsPoset R)
    (hnat : ∀ a b, R a b → a < b) :
    ReachNat R (fun _ _ => False) := by
  classical
  suffices h : ∀ n, ∀ R : Fin N → Fin N → Prop, IsPoset R →
      (∀ a b, R a b → a < b) → (pairs R).card = n →
      ReachNat R (fun _ _ => False) from h _ R hR hnat rfl
  intro n
  induction n using Nat.strong_induction_on with
  | _ n ih =>
    intro R hR hnat hcard
    by_cases hne : ∃ i j, R i j
    · obtain ⟨i, j, hcov⟩ := exists_cover hR hne
      have hij : i < j := hnat i j hcov.1
      have hlt : (pairs (removeRel R i j)).card < n := by
        rw [pairs_removeRel, ← hcard]
        exact Finset.card_erase_lt_of_mem (mem_pairs.mpr hcov.1)
      obtain ⟨hR', hnat'⟩ := removeRel_nat hR hnat hcov
      exact ReachNat.step ⟨i, j, hij, Or.inr ⟨hcov, rfl⟩⟩
        (ih _ hlt _ hR' hnat' rfl)
    · push_neg at hne
      have : R = (fun _ _ => False) := by
        funext a b
        exact propext ⟨fun h => (hne a b h).elim, fun h => h.elim⟩
      rw [this]
      exact ReachNat.refl _

/-- The naturally labelled move graph is connected. -/
theorem connected_nat {R T : Fin N → Fin N → Prop}
    (hR : IsPoset R) (hnatR : ∀ a b, R a b → a < b)
    (hT : IsPoset T) (hnatT : ∀ a b, T a b → a < b) :
    ReachNat R T :=
  ReachNat.trans (reachable_empty_nat R hR hnatR)
    (ReachNat.symm hT hnatT (reachable_empty_nat T hT hnatT))

/-- Every naturally labelled move-graph edge has positive probability;
with `connected_nat`, the naturally labelled kernel is irreducible. -/
theorem kernelNatP_pos_of_adjNat {x y : NatPosetState N}
    (h : AdjNat x.1 y.1) : 0 < kernelNatP S β x y := by
  obtain ⟨i, j, hij, (⟨hadd, hins⟩ | ⟨hcov, hrem⟩)⟩ := h
  · have hne : y ≠ x := by
      intro he
      apply hadd.2.1
      have : y.1 = x.1 := by rw [he]
      rw [hins] at this
      rw [← this]
      exact Or.inr ⟨rfl, rfl⟩
    have hflow : 0 < addFlowNat S β x y := by
      unfold addFlowNat
      apply Finset.sum_pos'
      · intro p _
        apply mul_nonneg (mul_nonneg (by positivity)
          (acceptAddNat_nonneg S β _ _ _))
        split_ifs <;> norm_num
      · refine ⟨(i, j), mem_natAddablePairs.mpr ⟨hadd, hij⟩, ?_⟩
        have hpos2 : 0 < acceptAddNat S β x.1 i j := by
          unfold acceptAddNat
          apply lt_min (by norm_num)
          apply mul_pos (Real.exp_pos _)
          apply div_pos
          · exact_mod_cast naCountNat_pos_of_addable hadd hij
          · exact_mod_cast coverCountNat_pos_of_cover
              (addable_insert_cover x.2.1 hadd) hij
        have hind : (if insertRel x.1 i j = y.1 then (1 : ℝ) else 0) = 1 := by
          simp [hins]
        rw [hind]
        have hpos1 : (0 : ℝ) < (1 / 2) / (naCountNat x.1 : ℝ) := by
          apply div_pos (by norm_num)
          exact_mod_cast naCountNat_pos_of_addable hadd hij
        positivity
    unfold kernelNatP
    simp [hne]
    have := removeFlowNat_nonneg S β x y
    linarith
  · have hne : y ≠ x := by
      intro he
      have h1 : y.1 = x.1 := by rw [he]
      rw [hrem] at h1
      have h2 : removeRel x.1 i j i j := by rw [h1]; exact hcov.1
      exact h2.2 ⟨rfl, rfl⟩
    have hflow : 0 < removeFlowNat S β x y := by
      unfold removeFlowNat
      apply Finset.sum_pos'
      · intro p _
        apply mul_nonneg (mul_nonneg (by positivity)
          (acceptRemoveNat_nonneg S β _ _ _))
        split_ifs <;> norm_num
      · refine ⟨(i, j), mem_natCoverPairs.mpr ⟨hcov, hij⟩, ?_⟩
        have hpos2 : 0 < acceptRemoveNat S β x.1 i j := by
          unfold acceptRemoveNat
          apply lt_min (by norm_num)
          apply mul_pos (Real.exp_pos _)
          apply div_pos
          · exact_mod_cast coverCountNat_pos_of_cover hcov hij
          · exact_mod_cast naCountNat_pos_of_addable
              (cover_remove_addable x.2.1 hcov) hij
        have hind : (if removeRel x.1 i j = y.1 then (1 : ℝ) else 0) = 1 := by
          simp [hrem]
        rw [hind]
        have hpos1 : (0 : ℝ) < (1 / 2) / (coverCountNat x.1 : ℝ) := by
          apply div_pos (by norm_num)
          exact_mod_cast coverCountNat_pos_of_cover hcov hij
        positivity
    unfold kernelNatP
    simp [hne]
    have := addFlowNat_nonneg S β x y
    linarith

/-- Cover-free naturally labelled states have self-loop at least `1/2`. -/
theorem kernelNatP_self_ge_half_of_coverCountNat_eq_zero
    {x : NatPosetState N} (h : coverCountNat x.1 = 0) :
    1 / 2 ≤ kernelNatP S β x x := by
  rw [kernelNatP_self]
  have hempty : natCoverPairs x.1 = ∅ := by
    rw [← Finset.card_eq_zero]; exact h
  have hadd := branch_mass_le_half (natAddablePairs x.1) (naCountNat x.1)
    rfl (fun p => acceptAddNat S β x.1 p.1 p.2)
    (fun p _ => acceptAddNat_le_one S β _ _ _)
  unfold acceptedMassNat
  simp [hempty]
  linarith

/-- Aperiodicity witness for the naturally labelled kernel. -/
theorem kernelNatP_aperiodic_witness :
    ∃ x : NatPosetState N, 0 < kernelNatP S β x x := by
  refine ⟨⟨fun _ _ => False, ⟨by constructor <;> simp, fun i j h => h.elim⟩⟩, ?_⟩
  have hcov : coverCountNat (fun _ _ => False : Fin N → Fin N → Prop) = 0 := by
    rw [coverCountNat_eq_zero_iff]
    intro i j _ h
    exact h.1
  have := kernelNatP_self_ge_half_of_coverCountNat_eq_zero (x := ⟨fun _ _ => False, ⟨by constructor <;> simp, fun i j h => h.elim⟩⟩) S β hcov
  linarith

end NaturalLabelling

/-! ## Executable kernel and refinement to `kernelNatP`

The abstract naturally labelled kernel `kernelNatP` is noncomputable:
relations are proposition-valued and its pair finsets are formed by
classical filtering.  This section closes most of that gap with an
executable kernel and a proved refinement (equivalence) to `kernelNatP`.

* An executable state is the finite set of related pairs
  (`ExecState N = Finset (Fin N × Fin N)`), with abstraction
  `execRel e i j := (i, j) ∈ e`.
* Addable/cover tests, move enumeration, counts, validity checking and
  successor construction (`insert`/`erase`) are plain computable
  definitions: no classical choice, no `noncomputable`.
* Transition probabilities are rational (`execKernelQ`), parametrised by
  acceptance oracles `accAdd accRem : Fin N × Fin N → ℚ`.  The only
  non-executable ingredient of the abstract kernel is thereby isolated:
  the real exponential inside the Hastings acceptance.  Everything else
  -- branch coin weights, uniform-within-branch proposal weights
  `(1/2)/na`, `(1/2)/L`, counts, successors, rejection self-loop and
  empty-branch boundaries -- is computed exactly in `ℚ`.
* `execKernelQ_cast_eq_kernelNatP`: whenever the oracles agree (after
  coercion to `ℝ`) with the abstract Hastings acceptances, the rational
  executable kernel, coerced to `ℝ`, *equals* `kernelNatP` entry by
  entry.  Hence detailed balance transfers to the executable kernel
  (`execKernelQ_detailed_balance`).

What this does not do: it does not verify the production C code, its
RNG, its floating-point `exp`, or the accept/reject draw.  It proves
that a concrete executable transition-matrix computation refines the
abstract kernel whose detailed balance is proved above, so the remaining
implementation gap is exactly: acceptance-oracle values (floating-point
`exp` in C), randomness, and C-vs-Lean code correspondence (the latter
checked entry by entry at small `N` by enumeration, not proved). -/

section Executable

variable {N : ℕ}

/-- Executable state: the finite set of related pairs. -/
abbrev ExecState (N : ℕ) := Finset (Fin N × Fin N)

/-- Abstraction of an executable state to a proposition-valued relation. -/
def execRel (e : ExecState N) : Fin N → Fin N → Prop :=
  fun i j => (i, j) ∈ e

/-- Computable addable test. -/
def execAddableB (e : ExecState N) (i j : Fin N) : Bool :=
  decide (i ≠ j ∧ (i, j) ∉ e ∧ (j, i) ∉ e ∧
    (∀ k, (k, i) ∈ e → (k, j) ∈ e) ∧ (∀ k, (j, k) ∈ e → (i, k) ∈ e))

/-- Computable cover test. -/
def execCoverB (e : ExecState N) (i j : Fin N) : Bool :=
  decide ((i, j) ∈ e ∧ ∀ k, ¬ ((i, k) ∈ e ∧ (k, j) ∈ e))

/-- Executable enumeration of addable pairs, `i < j` (production
convention). -/
def execAddablePairs (e : ExecState N) : Finset (Fin N × Fin N) :=
  Finset.univ.filter (fun p => execAddableB e p.1 p.2 && decide (p.1 < p.2))

/-- Executable enumeration of cover pairs, `i < j`. -/
def execCoverPairs (e : ExecState N) : Finset (Fin N × Fin N) :=
  Finset.univ.filter (fun p => execCoverB e p.1 p.2 && decide (p.1 < p.2))

/-- Executable addable count `na`. -/
def naExec (e : ExecState N) : ℕ := (execAddablePairs e).card

/-- Executable cover count `L`. -/
def coverExec (e : ExecState N) : ℕ := (execCoverPairs e).card

/-- Computable validity check: natural labelling, irreflexivity,
transitivity. -/
def execValidB (e : ExecState N) : Bool :=
  decide ((∀ p ∈ e, p.1 < p.2) ∧ (∀ a, (a, a) ∉ e) ∧
    ∀ a b c, (a, b) ∈ e → (b, c) ∈ e → (a, c) ∈ e)

theorem execAddableB_iff {e : ExecState N} {i j : Fin N} :
    execAddableB e i j = true ↔ Addable (execRel e) i j := by
  simp [execAddableB, Addable, execRel]

theorem execCoverB_iff {e : ExecState N} {i j : Fin N} :
    execCoverB e i j = true ↔ Cover (execRel e) i j := by
  simp [execCoverB, Cover, execRel]

theorem execAddablePairs_eq (e : ExecState N) :
    execAddablePairs e = natAddablePairs (execRel e) := by
  ext p
  simp [execAddablePairs, mem_natAddablePairs, execAddableB_iff]

theorem execCoverPairs_eq (e : ExecState N) :
    execCoverPairs e = natCoverPairs (execRel e) := by
  ext p
  simp [execCoverPairs, mem_natCoverPairs, execCoverB_iff]

theorem naExec_eq (e : ExecState N) :
    naExec e = naCountNat (execRel e) := by
  simp [naExec, naCountNat, execAddablePairs_eq]

theorem coverExec_eq (e : ExecState N) :
    coverExec e = coverCountNat (execRel e) := by
  simp [coverExec, coverCountNat, execCoverPairs_eq]

theorem execRel_insert (e : ExecState N) (p : Fin N × Fin N) :
    execRel (insert p e) = insertRel (execRel e) p.1 p.2 := by
  funext a b
  apply propext
  simp only [execRel, insertRel, Finset.mem_insert, Prod.ext_iff]
  tauto

theorem execRel_erase (e : ExecState N) (p : Fin N × Fin N) :
    execRel (e.erase p) = removeRel (execRel e) p.1 p.2 := by
  funext a b
  apply propext
  simp only [execRel, removeRel, Finset.mem_erase, ne_eq, Prod.ext_iff]
  tauto

theorem execState_ext_of_execRel_eq {e f : ExecState N}
    (h : execRel e = execRel f) : e = f := by
  ext p
  have := congrFun (congrFun h p.1) p.2
  simpa [execRel] using this

theorem execValidB_iff {e : ExecState N} :
    execValidB e = true ↔
      IsPoset (execRel e) ∧ ∀ i j, execRel e i j → i < j := by
  unfold execValidB IsPoset execRel
  simp only [decide_eq_true_eq]
  constructor
  · rintro ⟨hnat, hirr, htrans⟩
    exact ⟨⟨hirr, htrans⟩, fun i j hij => hnat (i, j) hij⟩
  · rintro ⟨⟨hirr, htrans⟩, hnat⟩
    exact ⟨fun p hp => hnat p.1 p.2 hp, hirr, htrans⟩

/-- The abstract naturally labelled state of a valid executable state. -/
def execAbsState (e : ExecState N) (h : execValidB e = true) :
    NatPosetState N :=
  ⟨execRel e, execValidB_iff.mp h⟩

theorem execAbsState_rel (e : ExecState N) (h : execValidB e = true) :
    (execAbsState e h).1 = execRel e := rfl

/-- Every abstract naturally labelled state has an executable
representation (constructed classically from the proposition-valued
relation; the executable objects themselves are computable). -/
theorem exec_repr_exists (x : NatPosetState N) :
    ∃ e : ExecState N, execValidB e = true ∧ execRel e = x.1 := by
  refine ⟨pairs x.1, ?_, ?_⟩
  · rw [execValidB_iff]
    constructor
    · constructor
      · intro a ha
        exact x.2.1.1 a (by simpa [execRel, mem_pairs] using ha)
      · intro a b c hab hbc
        have hab' : x.1 a b := by simpa [execRel, mem_pairs] using hab
        have hbc' : x.1 b c := by simpa [execRel, mem_pairs] using hbc
        have := x.2.1.2 a b c hab' hbc'
        simpa [execRel, mem_pairs] using this
    · intro i j hij
      exact x.2.2 i j (by simpa [execRel, mem_pairs] using hij)
  · funext a b
    simp [execRel, mem_pairs]

/-- One executable step, given the branch coin, the proposed pair and
the accept/reject outcome.  Randomness itself is an input, not proved. -/
def execStep (e : ExecState N) (addBranch accept : Bool)
    (p : Fin N × Fin N) : ExecState N :=
  if accept then (if addBranch then insert p e else e.erase p) else e

theorem execStep_reject (e : ExecState N) (addBranch : Bool)
    (p : Fin N × Fin N) : execStep e addBranch false p = e := rfl

theorem execStep_accept_add (e : ExecState N) (p : Fin N × Fin N) :
    execStep e true true p = insert p e := rfl

theorem execStep_accept_remove (e : ExecState N) (p : Fin N × Fin N) :
    execStep e false true p = e.erase p := rfl

theorem execValidB_insert_of_addable {e : ExecState N}
    (he : execValidB e = true) {p : Fin N × Fin N}
    (hp : p ∈ execAddablePairs e) :
    execValidB (insert p e) = true := by
  rw [execValidB_iff, execRel_insert]
  have hp' : p ∈ natAddablePairs (execRel e) := by
    rwa [execAddablePairs_eq] at hp
  have hadd : Addable (execRel e) p.1 p.2 :=
    (mem_natAddablePairs.mp hp').1
  have hij : p.1 < p.2 := (mem_natAddablePairs.mp hp').2
  have hval := execValidB_iff.mp he
  exact insertRel_nat hval.1 hval.2 hadd hij

theorem execValidB_erase_of_cover {e : ExecState N}
    (he : execValidB e = true) {p : Fin N × Fin N}
    (hp : p ∈ execCoverPairs e) :
    execValidB (e.erase p) = true := by
  rw [execValidB_iff, execRel_erase]
  have hp' : p ∈ natCoverPairs (execRel e) := by
    rwa [execCoverPairs_eq] at hp
  have hcov : Cover (execRel e) p.1 p.2 :=
    (mem_natCoverPairs.mp hp').1
  have hval := execValidB_iff.mp he
  exact removeRel_nat hval.1 hval.2 hcov

/-- Executable accepted-move mass in `ℚ`, given acceptance oracles. -/
def execAcceptedMassQ (e : ExecState N)
    (accAdd accRem : Fin N × Fin N → ℚ) : ℚ :=
  (∑ p ∈ execAddablePairs e, (1 / 2) / (naExec e : ℚ) * accAdd p) +
    ∑ p ∈ execCoverPairs e, (1 / 2) / (coverExec e : ℚ) * accRem p

/-- Executable transition kernel in `ℚ`: fair branch coin, uniform
within-branch proposal, oracle acceptance, rejection self-loop,
empty-branch boundaries (empty sums).  Computable given the oracles. -/
def execKernelQ (e : ExecState N)
    (accAdd accRem : Fin N × Fin N → ℚ) (f : ExecState N) : ℚ :=
  (∑ p ∈ execAddablePairs e, (1 / 2) / (naExec e : ℚ) * accAdd p *
      (if insert p e = f then 1 else 0)) +
    (∑ p ∈ execCoverPairs e, (1 / 2) / (coverExec e : ℚ) * accRem p *
      (if e.erase p = f then 1 else 0)) +
    (if f = e then 1 - execAcceptedMassQ e accAdd accRem else 0)

variable (S : (Fin N → Fin N → Prop) → ℝ) (β : ℝ)

theorem execAcceptedMassQ_cast_eq {e : ExecState N}
    (he : execValidB e = true)
    (accAdd accRem : Fin N × Fin N → ℚ)
    (hAdd : ∀ p ∈ execAddablePairs e,
      (accAdd p : ℝ) = acceptAddNat S β (execRel e) p.1 p.2)
    (hRem : ∀ p ∈ execCoverPairs e,
      (accRem p : ℝ) = acceptRemoveNat S β (execRel e) p.1 p.2) :
    ((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ) =
      acceptedMassNat S β (execAbsState e he) := by
  unfold execAcceptedMassQ acceptedMassNat
  simp only [execAbsState]
  rw [execAddablePairs_eq, execCoverPairs_eq]
  push_cast
  refine congrArg₂ (· + ·) ?_ ?_
  · apply Finset.sum_congr rfl
    intro p hp
    rw [hAdd p (by rw [execAddablePairs_eq]; exact hp), naExec_eq]
  · apply Finset.sum_congr rfl
    intro p hp
    rw [hRem p (by rw [execCoverPairs_eq]; exact hp), coverExec_eq]

/-- Refinement: the executable rational kernel, coerced to `ℝ`, equals
the abstract naturally labelled kernel `kernelNatP` entry by entry,
provided the acceptance oracles agree with the abstract Hastings
acceptances. -/
theorem execKernelQ_cast_eq_kernelNatP {e f : ExecState N}
    (he : execValidB e = true)
    (accAdd accRem : Fin N × Fin N → ℚ)
    (hAdd : ∀ p ∈ execAddablePairs e,
      (accAdd p : ℝ) = acceptAddNat S β (execRel e) p.1 p.2)
    (hRem : ∀ p ∈ execCoverPairs e,
      (accRem p : ℝ) = acceptRemoveNat S β (execRel e) p.1 p.2)
    (y : NatPosetState N) (hy : execRel f = y.1) :
    ((execKernelQ e accAdd accRem f : ℚ) : ℝ) =
      kernelNatP S β (execAbsState e he) y := by
  unfold execKernelQ kernelNatP addFlowNat removeFlowNat
  simp only [execAbsState]
  rw [execAddablePairs_eq, execCoverPairs_eq]
  push_cast
  have hdiag : (((if f = e then
        1 - execAcceptedMassQ e accAdd accRem else 0 : ℚ)) : ℝ) =
      (if y = execAbsState e he then
        1 - acceptedMassNat S β (execAbsState e he) else 0) := by
    by_cases hfe : f = e
    · have hyx : y = execAbsState e he := by
        apply Subtype.ext
        show y.1 = execRel e
        rw [← hy, hfe]
      simp [hfe, hyx, execAcceptedMassQ_cast_eq S β he accAdd accRem hAdd hRem]
    · have hyx : y ≠ execAbsState e he := by
        intro h
        apply hfe
        apply execState_ext_of_execRel_eq
        rw [hy, h]
        rfl
      simp [hfe, hyx]
  rw [hdiag]
  refine congrArg₂ (· + ·) ?_ rfl
  refine congrArg₂ (· + ·) ?_ ?_
  · apply Finset.sum_congr rfl
    intro p hp
    have hp' : p ∈ execAddablePairs e := by
      rw [execAddablePairs_eq]; exact hp
    rw [hAdd p hp', naExec_eq]
    by_cases h : insert p e = f
    · have h2 : insertRel (execRel e) p.1 p.2 = y.1 := by
        rw [← execRel_insert, h, hy]
      simp [h, h2]
    · have h2 : insertRel (execRel e) p.1 p.2 ≠ y.1 := by
        intro h2
        apply h
        apply execState_ext_of_execRel_eq
        rw [execRel_insert, h2, hy]
      simp [h, h2]
  · apply Finset.sum_congr rfl
    intro p hp
    have hp' : p ∈ execCoverPairs e := by
      rw [execCoverPairs_eq]; exact hp
    rw [hRem p hp', coverExec_eq]
    by_cases h : e.erase p = f
    · have h2 : removeRel (execRel e) p.1 p.2 = y.1 := by
        rw [← execRel_erase, h, hy]
      simp [h, h2]
    · have h2 : removeRel (execRel e) p.1 p.2 ≠ y.1 := by
        intro h2
        apply h
        apply execState_ext_of_execRel_eq
        rw [execRel_erase, h2, hy]
      simp [h, h2]

/-- Detailed balance transfers to the executable kernel. -/
theorem execKernelQ_detailed_balance {e f : ExecState N}
    (he : execValidB e = true) (hf : execValidB f = true)
    (accAddE accRemE accAddF accRemF : Fin N × Fin N → ℚ)
    (hAddE : ∀ p ∈ execAddablePairs e,
      (accAddE p : ℝ) = acceptAddNat S β (execRel e) p.1 p.2)
    (hRemE : ∀ p ∈ execCoverPairs e,
      (accRemE p : ℝ) = acceptRemoveNat S β (execRel e) p.1 p.2)
    (hAddF : ∀ p ∈ execAddablePairs f,
      (accAddF p : ℝ) = acceptAddNat S β (execRel f) p.1 p.2)
    (hRemF : ∀ p ∈ execCoverPairs f,
      (accRemF p : ℝ) = acceptRemoveNat S β (execRel f) p.1 p.2) :
    weightNat S β (execAbsState e he) *
        ((execKernelQ e accAddE accRemE f : ℚ) : ℝ) =
      weightNat S β (execAbsState f hf) *
        ((execKernelQ f accAddF accRemF e : ℚ) : ℝ) := by
  rw [execKernelQ_cast_eq_kernelNatP S β he accAddE accRemE hAddE hRemE
      (execAbsState f hf) rfl,
    execKernelQ_cast_eq_kernelNatP S β hf accAddF accRemF hAddF hRemF
      (execAbsState e he) rfl]
  exact kernelNatP_detailed_balance S β _ _


/-- Branch-weight bound: a fair-coin branch proposing uniformly from a
finset `A` transmits at most half of a uniform per-move error `ε` into
any single matrix entry (or into the branch's accepted mass). -/
theorem abs_branch_weighted_sum_le {ι : Type*} (A : Finset ι)
    (δ ind : ι → ℝ) {ε : ℝ} (hε : 0 ≤ ε)
    (hδ : ∀ p ∈ A, |δ p| ≤ ε) (hind : ∀ p ∈ A, |ind p| ≤ 1) :
    |∑ p ∈ A, (1 / 2) / (A.card : ℝ) * δ p * ind p| ≤ ε / 2 := by
  have hw : 0 ≤ (1 / 2) / (A.card : ℝ) := by positivity
  calc |∑ p ∈ A, (1 / 2) / (A.card : ℝ) * δ p * ind p|
      ≤ ∑ p ∈ A, |(1 / 2) / (A.card : ℝ) * δ p * ind p| :=
        Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _p ∈ A, (1 / 2) / (A.card : ℝ) * ε := by
        apply Finset.sum_le_sum
        intro p hp
        calc |(1 / 2) / (A.card : ℝ) * δ p * ind p|
            = (1 / 2) / (A.card : ℝ) * |δ p| * |ind p| := by
              rw [abs_mul, abs_mul, abs_of_nonneg hw]
          _ ≤ (1 / 2) / (A.card : ℝ) * ε * 1 :=
              mul_le_mul (mul_le_mul_of_nonneg_left (hδ p hp) hw)
                (hind p hp) (abs_nonneg _) (mul_nonneg hw hε)
          _ = (1 / 2) / (A.card : ℝ) * ε := by ring
    _ ≤ ε / 2 := by
        rw [Finset.sum_const, nsmul_eq_mul]
        by_cases hc : A.card = 0
        · simp only [hc, Nat.cast_zero, zero_mul]
          linarith
        · have hc' : (A.card : ℝ) ≠ 0 := by exact_mod_cast hc
          have h : (A.card : ℝ) * ((1 / 2) / (A.card : ℝ) * ε) = ε / 2 := by
            field_simp
            ring
          rw [h]

/-- Oracle approximation, accepted mass: if every acceptance oracle
value is within `ε` of the exact Hastings acceptance, the executable
accepted mass is within `ε` of the abstract one (`ε / 2` from each of
the two branches). -/
theorem execAcceptedMassQ_approx {e : ExecState N}
    (he : execValidB e = true)
    (accAdd accRem : Fin N × Fin N → ℚ) {ε : ℝ} (hε : 0 ≤ ε)
    (hAdd : ∀ p ∈ execAddablePairs e,
      |(accAdd p : ℝ) - acceptAddNat S β (execRel e) p.1 p.2| ≤ ε)
    (hRem : ∀ p ∈ execCoverPairs e,
      |(accRem p : ℝ) - acceptRemoveNat S β (execRel e) p.1 p.2| ≤ ε) :
    |((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ) -
      acceptedMassNat S β (execAbsState e he)| ≤ ε := by
  have hA : |(∑ p ∈ natAddablePairs (execRel e),
        (1 / 2) / (naCountNat (execRel e) : ℝ) * (accAdd p : ℝ)) -
      ∑ p ∈ natAddablePairs (execRel e),
        (1 / 2) / (naCountNat (execRel e) : ℝ) *
          acceptAddNat S β (execRel e) p.1 p.2| ≤ ε / 2 := by
    have h := abs_branch_weighted_sum_le (natAddablePairs (execRel e))
      (fun p => (accAdd p : ℝ) - acceptAddNat S β (execRel e) p.1 p.2)
      (fun _ => 1) hε
      (fun p hp => hAdd p (by rw [execAddablePairs_eq]; exact hp))
      (fun p _ => by simp)
    refine h.trans_eq' ?_
    congr 1
    rw [← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro p _
    unfold naCountNat
    ring
  have hR : |(∑ p ∈ natCoverPairs (execRel e),
        (1 / 2) / (coverCountNat (execRel e) : ℝ) * (accRem p : ℝ)) -
      ∑ p ∈ natCoverPairs (execRel e),
        (1 / 2) / (coverCountNat (execRel e) : ℝ) *
          acceptRemoveNat S β (execRel e) p.1 p.2| ≤ ε / 2 := by
    have h := abs_branch_weighted_sum_le (natCoverPairs (execRel e))
      (fun p => (accRem p : ℝ) - acceptRemoveNat S β (execRel e) p.1 p.2)
      (fun _ => 1) hε
      (fun p hp => hRem p (by rw [execCoverPairs_eq]; exact hp))
      (fun p _ => by simp)
    refine h.trans_eq' ?_
    congr 1
    rw [← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro p _
    unfold coverCountNat
    ring
  unfold execAcceptedMassQ acceptedMassNat
  simp only [execAbsState]
  rw [execAddablePairs_eq, execCoverPairs_eq]
  push_cast
  simp only [naExec_eq, coverExec_eq]
  calc |(∑ p ∈ natAddablePairs (execRel e),
          (1 / 2) / (naCountNat (execRel e) : ℝ) * (accAdd p : ℝ) +
        ∑ p ∈ natCoverPairs (execRel e),
          (1 / 2) / (coverCountNat (execRel e) : ℝ) * (accRem p : ℝ)) -
      ((∑ p ∈ natAddablePairs (execRel e),
          (1 / 2) / (naCountNat (execRel e) : ℝ) *
            acceptAddNat S β (execRel e) p.1 p.2) +
        ∑ p ∈ natCoverPairs (execRel e),
          (1 / 2) / (coverCountNat (execRel e) : ℝ) *
            acceptRemoveNat S β (execRel e) p.1 p.2)|
      ≤ |(∑ p ∈ natAddablePairs (execRel e),
            (1 / 2) / (naCountNat (execRel e) : ℝ) * (accAdd p : ℝ)) -
          ∑ p ∈ natAddablePairs (execRel e),
            (1 / 2) / (naCountNat (execRel e) : ℝ) *
              acceptAddNat S β (execRel e) p.1 p.2| +
        |(∑ p ∈ natCoverPairs (execRel e),
            (1 / 2) / (coverCountNat (execRel e) : ℝ) * (accRem p : ℝ)) -
          ∑ p ∈ natCoverPairs (execRel e),
            (1 / 2) / (coverCountNat (execRel e) : ℝ) *
              acceptRemoveNat S β (execRel e) p.1 p.2| := by
        have h := abs_add_le
          ((∑ p ∈ natAddablePairs (execRel e),
              (1 / 2) / (naCountNat (execRel e) : ℝ) * (accAdd p : ℝ)) -
            ∑ p ∈ natAddablePairs (execRel e),
              (1 / 2) / (naCountNat (execRel e) : ℝ) *
                acceptAddNat S β (execRel e) p.1 p.2)
          ((∑ p ∈ natCoverPairs (execRel e),
              (1 / 2) / (coverCountNat (execRel e) : ℝ) * (accRem p : ℝ)) -
            ∑ p ∈ natCoverPairs (execRel e),
              (1 / 2) / (coverCountNat (execRel e) : ℝ) *
                acceptRemoveNat S β (execRel e) p.1 p.2)
        refine h.trans_eq' ?_
        congr 1
        ring
    _ ≤ ε / 2 + ε / 2 := add_le_add hA hR
    _ = ε := by ring

/-- Oracle approximation, add flow: within `ε / 2` entry by entry. -/
theorem execAddFlow_approx {e f : ExecState N}
    (he : execValidB e = true)
    (accAdd : Fin N × Fin N → ℚ) {ε : ℝ} (hε : 0 ≤ ε)
    (hAdd : ∀ p ∈ execAddablePairs e,
      |(accAdd p : ℝ) - acceptAddNat S β (execRel e) p.1 p.2| ≤ ε)
    (y : NatPosetState N) (hy : execRel f = y.1) :
    |(∑ p ∈ execAddablePairs e, (1 / 2) / (naExec e : ℝ) *
        (accAdd p : ℝ) * (if insert p e = f then 1 else 0)) -
      addFlowNat S β (execAbsState e he) y| ≤ ε / 2 := by
  have h := abs_branch_weighted_sum_le (natAddablePairs (execRel e))
    (fun p => (accAdd p : ℝ) - acceptAddNat S β (execRel e) p.1 p.2)
    (fun p => if insertRel (execRel e) p.1 p.2 = y.1 then 1 else 0) hε
    (fun p hp => hAdd p (by rw [execAddablePairs_eq]; exact hp))
    (fun p _ => by dsimp only; split_ifs <;> simp)
  refine h.trans_eq' ?_
  congr 1
  unfold addFlowNat
  simp only [execAbsState]
  rw [execAddablePairs_eq]
  rw [← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro p _
  rw [naExec_eq]
  unfold naCountNat
  by_cases hins : insert p e = f
  · have h2 : insertRel (execRel e) p.1 p.2 = y.1 := by
      rw [← execRel_insert, hins, hy]
    simp [hins, h2]
    ring
  · have h2 : insertRel (execRel e) p.1 p.2 ≠ y.1 := by
      intro h2
      apply hins
      apply execState_ext_of_execRel_eq
      rw [execRel_insert, h2, hy]
    simp [hins, h2]

/-- Oracle approximation, remove flow: within `ε / 2` entry by entry. -/
theorem execRemoveFlow_approx {e f : ExecState N}
    (he : execValidB e = true)
    (accRem : Fin N × Fin N → ℚ) {ε : ℝ} (hε : 0 ≤ ε)
    (hRem : ∀ p ∈ execCoverPairs e,
      |(accRem p : ℝ) - acceptRemoveNat S β (execRel e) p.1 p.2| ≤ ε)
    (y : NatPosetState N) (hy : execRel f = y.1) :
    |(∑ p ∈ execCoverPairs e, (1 / 2) / (coverExec e : ℝ) *
        (accRem p : ℝ) * (if e.erase p = f then 1 else 0)) -
      removeFlowNat S β (execAbsState e he) y| ≤ ε / 2 := by
  have h := abs_branch_weighted_sum_le (natCoverPairs (execRel e))
    (fun p => (accRem p : ℝ) - acceptRemoveNat S β (execRel e) p.1 p.2)
    (fun p => if removeRel (execRel e) p.1 p.2 = y.1 then 1 else 0) hε
    (fun p hp => hRem p (by rw [execCoverPairs_eq]; exact hp))
    (fun p _ => by dsimp only; split_ifs <;> simp)
  refine h.trans_eq' ?_
  congr 1
  unfold removeFlowNat
  simp only [execAbsState]
  rw [execCoverPairs_eq]
  rw [← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro p _
  rw [coverExec_eq]
  unfold coverCountNat
  by_cases her : e.erase p = f
  · have h2 : removeRel (execRel e) p.1 p.2 = y.1 := by
      rw [← execRel_erase, her, hy]
    simp [her, h2]
    ring
  · have h2 : removeRel (execRel e) p.1 p.2 ≠ y.1 := by
      intro h2
      apply her
      apply execState_ext_of_execRel_eq
      rw [execRel_erase, h2, hy]
    simp [her, h2]


/-- Cast decomposition of the executable kernel into add flow, remove
flow and rejection diagonal, in `ℝ`. -/
theorem execKernelQ_cast_decomp (e f : ExecState N)
    (accAdd accRem : Fin N × Fin N → ℚ) :
    ((execKernelQ e accAdd accRem f : ℚ) : ℝ) =
      (∑ p ∈ execAddablePairs e, (1 / 2) / (naExec e : ℝ) *
          (accAdd p : ℝ) * (if insert p e = f then 1 else 0)) +
        (∑ p ∈ execCoverPairs e, (1 / 2) / (coverExec e : ℝ) *
          (accRem p : ℝ) * (if e.erase p = f then 1 else 0)) +
        (if f = e then
          1 - ((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ) else 0) := by
  unfold execKernelQ
  push_cast
  refine congrArg₂ (· + ·) (congrArg₂ (· + ·) ?_ ?_) ?_
  · apply Finset.sum_congr rfl
    intro p _
    split <;> simp
  · apply Finset.sum_congr rfl
    intro p _
    split <;> simp
  · split <;> simp


/-- Oracle approximation, off-diagonal entries: if every acceptance
oracle value is within `ε` of the exact Hastings acceptance, every
off-diagonal entry of the executable kernel is within `ε / 2` of
`kernelNatP`.  Only one branch can reach an off-diagonal state (an add
successor has one more relation, a remove successor one fewer), and a
branch transmits at most half the oracle error. -/
theorem execKernelQ_approx_offdiag {e f : ExecState N}
    (he : execValidB e = true)
    (accAdd accRem : Fin N × Fin N → ℚ) {ε : ℝ} (hε : 0 ≤ ε)
    (hAdd : ∀ p ∈ execAddablePairs e,
      |(accAdd p : ℝ) - acceptAddNat S β (execRel e) p.1 p.2| ≤ ε)
    (hRem : ∀ p ∈ execCoverPairs e,
      |(accRem p : ℝ) - acceptRemoveNat S β (execRel e) p.1 p.2| ≤ ε)
    (y : NatPosetState N) (hy : execRel f = y.1) (hf : f ≠ e) :
    |((execKernelQ e accAdd accRem f : ℚ) : ℝ) -
      kernelNatP S β (execAbsState e he) y| ≤ ε / 2 := by
  have hyx : y ≠ execAbsState e he := by
    intro h
    apply hf
    apply execState_ext_of_execRel_eq
    rw [hy, h]
    rfl
  have hA := execAddFlow_approx S β he accAdd hε hAdd y hy
  have hR := execRemoveFlow_approx S β he accRem hε hRem y hy
  rw [execKernelQ_cast_decomp]
  unfold kernelNatP
  rw [if_neg hf, if_neg hyx]
  by_cases hex : ∃ p ∈ execAddablePairs e, insert p e = f
  · -- Add branch reaches `f`; remove branch cannot.
    obtain ⟨p, hp, hpf⟩ := hex
    have hpnot : p ∉ e := by
      have hadd : Addable (execRel e) p.1 p.2 :=
        (mem_natAddablePairs.mp (by rwa [execAddablePairs_eq] at hp)).1
      exact fun h => hadd.2.1 (by simpa [execRel] using h)
    have herase : ∀ q ∈ execCoverPairs e, e.erase q ≠ f := by
      intro q hq h
      have hqe : q ∈ e := by
        have hcov : Cover (execRel e) q.1 q.2 :=
          (mem_natCoverPairs.mp (by rwa [execCoverPairs_eq] at hq)).1
        simpa [execRel] using hcov.1
      have hcard : (e.erase q).card = f.card := by rw [h]
      rw [Finset.card_erase_of_mem hqe, ← hpf,
        Finset.card_insert_of_not_mem hpnot] at hcard
      omega
    have hR0 : (∑ q ∈ execCoverPairs e, (1 / 2) / (coverExec e : ℝ) *
        (accRem q : ℝ) * (if e.erase q = f then 1 else 0)) = 0 := by
      apply Finset.sum_eq_zero
      intro q hq
      rw [if_neg (herase q hq)]
      ring
    have hR0' : removeFlowNat S β (execAbsState e he) y = 0 := by
      unfold removeFlowNat
      apply Finset.sum_eq_zero
      intro q hq
      have hq' : q ∈ execCoverPairs e := by
        rw [execCoverPairs_eq]; exact hq
      have hne : removeRel (execAbsState e he).1 q.1 q.2 ≠ y.1 := by
        intro h2
        apply herase q hq'
        apply execState_ext_of_execRel_eq
        rw [execRel_erase]
        exact h2.trans hy.symm
      rw [if_neg hne]
      ring
    simp only [hR0, hR0', add_zero, zero_add]
    exact hA
  · -- Add branch cannot reach `f`; only the remove branch contributes.
    have hA0 : (∑ p ∈ execAddablePairs e, (1 / 2) / (naExec e : ℝ) *
        (accAdd p : ℝ) * (if insert p e = f then 1 else 0)) = 0 := by
      apply Finset.sum_eq_zero
      intro p hp
      rw [if_neg (fun h => hex ⟨p, hp, h⟩)]
      ring
    have hA0' : addFlowNat S β (execAbsState e he) y = 0 := by
      unfold addFlowNat
      apply Finset.sum_eq_zero
      intro p hp
      have hp' : p ∈ execAddablePairs e := by
        rw [execAddablePairs_eq]; exact hp
      have hne : insertRel (execAbsState e he).1 p.1 p.2 ≠ y.1 := by
        intro h2
        apply hex
        refine ⟨p, hp', ?_⟩
        apply execState_ext_of_execRel_eq
        rw [execRel_insert]
        exact h2.trans hy.symm
      rw [if_neg hne]
      ring
    simp only [hA0, hA0', zero_add, add_zero]
    exact hR

/-- Oracle approximation, all entries: if every acceptance oracle value
is within `ε` of the exact Hastings acceptance, every entry of the
executable kernel is within `ε` of `kernelNatP`.  The diagonal is the
worst case: both branches feed the rejection mass, contributing
`ε / 2` each; off-diagonal entries are within `ε / 2`
(`execKernelQ_approx_offdiag`).  In particular floating-point
acceptance errors of size `ε` perturb matrix entries by at most `ε`,
with no amplification. -/
theorem execKernelQ_approx {e f : ExecState N}
    (he : execValidB e = true)
    (accAdd accRem : Fin N × Fin N → ℚ) {ε : ℝ} (hε : 0 ≤ ε)
    (hAdd : ∀ p ∈ execAddablePairs e,
      |(accAdd p : ℝ) - acceptAddNat S β (execRel e) p.1 p.2| ≤ ε)
    (hRem : ∀ p ∈ execCoverPairs e,
      |(accRem p : ℝ) - acceptRemoveNat S β (execRel e) p.1 p.2| ≤ ε)
    (y : NatPosetState N) (hy : execRel f = y.1) :
    |((execKernelQ e accAdd accRem f : ℚ) : ℝ) -
      kernelNatP S β (execAbsState e he) y| ≤ ε := by
  by_cases hf : f = e
  · have hf' : e = f := hf.symm
    subst hf'
    have hyx : y = execAbsState e he := by
      apply Subtype.ext
      show y.1 = execRel e
      rw [← hy]
    have hM := execAcceptedMassQ_approx S β he accAdd accRem hε hAdd hRem
    have hA0 : (∑ p ∈ execAddablePairs e, (1 / 2) / (naExec e : ℝ) *
        (accAdd p : ℝ) * (if insert p e = e then 1 else 0)) = 0 := by
      apply Finset.sum_eq_zero
      intro p hp
      have hpnot : p ∉ e := by
        have hadd : Addable (execRel e) p.1 p.2 :=
          (mem_natAddablePairs.mp (by rwa [execAddablePairs_eq] at hp)).1
        exact fun h => hadd.2.1 (by simpa [execRel] using h)
      rw [if_neg (fun h => hpnot (by rw [← h]; exact Finset.mem_insert_self p e))]
      ring
    have hR0 : (∑ q ∈ execCoverPairs e, (1 / 2) / (coverExec e : ℝ) *
        (accRem q : ℝ) * (if e.erase q = e then 1 else 0)) = 0 := by
      apply Finset.sum_eq_zero
      intro q hq
      have hqe : q ∈ e := by
        have hcov : Cover (execRel e) q.1 q.2 :=
          (mem_natCoverPairs.mp (by rwa [execCoverPairs_eq] at hq)).1
        simpa [execRel] using hcov.1
      rw [if_neg (fun h => (Finset.not_mem_erase q e) (by rw [h]; exact hqe))]
      ring
    have hA0' : addFlowNat S β (execAbsState e he) y = 0 := by
      unfold addFlowNat
      apply Finset.sum_eq_zero
      intro p hp
      have hadd : Addable (execAbsState e he).1 p.1 p.2 :=
        (mem_natAddablePairs.mp hp).1
      have hne : insertRel (execAbsState e he).1 p.1 p.2 ≠ y.1 := by
        intro h2
        apply hadd.2.1
        have h3 : insertRel (execAbsState e he).1 p.1 p.2 p.1 p.2 :=
          Or.inr ⟨rfl, rfl⟩
        rw [h2, hyx] at h3
        exact h3
      rw [if_neg hne]
      ring
    have hR0' : removeFlowNat S β (execAbsState e he) y = 0 := by
      unfold removeFlowNat
      apply Finset.sum_eq_zero
      intro q hq
      have hcov : Cover (execAbsState e he).1 q.1 q.2 :=
        (mem_natCoverPairs.mp hq).1
      have hne : removeRel (execAbsState e he).1 q.1 q.2 ≠ y.1 := by
        intro h2
        have h3 : (execAbsState e he).1 q.1 q.2 := hcov.1
        rw [← hyx, ← h2] at h3
        exact h3.2 ⟨rfl, rfl⟩
      rw [if_neg hne]
      ring
    rw [execKernelQ_cast_decomp]
    unfold kernelNatP
    rw [if_pos rfl, if_pos hyx, hA0, hR0, hA0', hR0']
    simp only [zero_add]
    have h : |(1 - ((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ)) -
        (1 - acceptedMassNat S β (execAbsState e he))| =
        |((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ) -
          acceptedMassNat S β (execAbsState e he)| := by
      rw [show (1 - ((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ)) -
          (1 - acceptedMassNat S β (execAbsState e he)) =
          -(((execAcceptedMassQ e accAdd accRem : ℚ) : ℝ) -
            acceptedMassNat S β (execAbsState e he)) by ring, abs_neg]
    rw [h]
    exact hM
  · have h := execKernelQ_approx_offdiag S β he accAdd accRem hε hAdd hRem
      y hy hf
    linarith

/- Executable sanity checks, evaluated at build time. -/
/-- info: 3 -/
#guard_msgs in
#eval naExec (∅ : ExecState 3)

/-- info: 2 -/
#guard_msgs in
#eval coverExec ({(0, 1), (1, 2), (0, 2)} : ExecState 3)

/-- info: (1 : Rat)/6 -/
#guard_msgs in
#eval execKernelQ (∅ : ExecState 3) (fun _ => 1) (fun _ => 1) {(0, 1)}

end Executable

end CausalSet
