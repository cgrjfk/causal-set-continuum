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

end CausalSet
