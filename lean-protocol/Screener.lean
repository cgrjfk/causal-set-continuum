/-!
# Causal-set screener, formalized (pilot)

Formalizes the manifoldlikeness screening panel used in the screening-dynamics
study, mirroring the Python implementation
(`screening-data-repo/scripts/.../pilot.py: observables`, `estimators.py`):

* naturally labelled poset: adjacency `rel i j = true` means `i ≺ j`,
  only possible for `i < j` (assumed of inputs, as in Python);
* `height` = length of longest chain (rank DP over labels);
* `linkFrac` = (#cover relations) / (#relations), kept as a pair of
  naturals and compared by cross-multiplication (no floats);
* `dIntDefined`: Python's `d_int` is `d_mm(f_int)` where `f_int` aggregates
  ordering fractions over intervals with interior size `≥ max(4, N/16)`;
  it is NaN (undefined) iff fewer than 5 such intervals, the denominator
  vanishes, or `f_int = 0` (`d_mm(f) = NaN` for `f ≤ 0`; the pilot missed
  this third case, fixed here — a 3-layer poset has `f_int = 0`).
  The real-valued `d_mm` inversion (Gamma functions) is *not* formalized;
  what the panel needs — and what caused the FPR-0.71 hole when skipped —
  is the definedness predicate, which is exact integer arithmetic.
* `dIntWindowInner/Outer`: the numeric window `3.1 ≤ d_int ≤ 4.9` (Python
  `pass_frac`) converted, via strict antitonicity of `mm_f`, to rational
  bounds on `f_int = fIntNum / fIntDen`.  Inner bounds are *sufficient*,
  outer bounds *necessary*; they differ by `10⁻⁹` in `f_int` and sandwich
  the true thresholds `mm_f(4.9)`, `mm_f(3.1)` (external high-precision
  numeric certificate, not a Lean proof — Gamma is not formalized).
  The abstract antitone equivalence itself *is* proved
  (`window_iff_of_strict_antitone`).
* `rankDP`/`heightDP`: iterative DP versions of `rank`/`height`, proved
  equal to the naive definitions, so computation scales to `N ≥ 64`
  (naive `rank` is exponential).
* Panel verdict: `dIntDefined ∧ height ∈ [hLo, hHi] ∧ linkFrac ∈ [lfLo, lfHi]`
  with rational bounds given as numerator/denominator pairs.
  Undefined `d_int` therefore rejects by construction (theorem below).

Only Lean core is used (no Mathlib), so this file compiles standalone with
`lean Screener.lean`.
-/

namespace Screener

/-- A naturally labelled causal set on `n` elements, by its adjacency matrix. -/
structure Causet where
  n : Nat
  rel : Nat → Nat → Bool

namespace Causet

/-- All label pairs `(i, j)` with `i, j < n`. -/
def pairs (c : Causet) : List (Nat × Nat) :=
  (List.range c.n).flatMap fun i => (List.range c.n).map fun j => (i, j)

/-- Number of related pairs `i ≺ j` with `i, j < n`. -/
def relCount (c : Causet) : Nat :=
  (pairs c).countP fun p => c.rel p.1 p.2

/-- Elements strictly inside the interval `[i, j]`: {k : i ≺ k ≺ j}. -/
def interiorList (c : Causet) (i j : Nat) : List Nat :=
  (List.range c.n).filter fun k => c.rel i k && c.rel k j

/-- Interior size of the interval `[i, j]`: #{k : i ≺ k ≺ j}. -/
def interior (c : Causet) (i j : Nat) : Nat :=
  (interiorList c i j).length

/-- Number of cover relations (links): related pairs with empty interior.
    Python: `nk[0] = #{(i,j) : A[i,j] ∧ (A²)[i,j] = 0}`. -/
def linkCount (c : Causet) : Nat :=
  (pairs c).countP fun p => c.rel p.1 p.2 && interior c p.1 p.2 == 0

/-- Rank DP: `rank j = 1 + max {rank i : i ≺ j}`, `1` if no predecessors.
    Recursion on the label is valid under natural labelling (`i ≺ j → i < j`),
    exactly as in the Python loop over `j = 0, …, N-1`. -/
def rank (c : Causet) (j : Nat) : Nat :=
  1 + ((List.range j).filter (fun i => c.rel i j)).attach.foldl
        (fun acc i => max acc (rank c i.1)) 0
termination_by j
decreasing_by
  exact List.mem_range.mp (List.mem_filter.mp i.2).1

/-- Height = length of the longest chain. Python: `rank.max()`. -/
def height (c : Causet) : Nat :=
  (List.range c.n).foldl (fun acc j => max acc (rank c j)) 0

/-- DP table: `ranksUpTo c k = [rank c 0, …, rank c (k-1)]`, built
    iteratively in label order exactly like the Python loop
    (`for j in range(N): rank[j] = 1 + rank[prev].max()`).
    Each step scans predecessors `< k` and looks up already-computed
    ranks, so the whole table costs `O(k²)` instead of the naive
    recursion's exponential recomputation.  Proved equal to `rank`
    below (`ranksUpTo_getD`, `rankDP_eq_rank`). -/
def ranksUpTo (c : Causet) : Nat → List Nat
  | 0 => []
  | k + 1 =>
      let prev := ranksUpTo c k
      prev ++ [1 + ((List.range k).filter (fun i => c.rel i k)).foldl
                (fun acc i => max acc (prev.getD i 0)) 0]

/-- DP rank of a single label, from the iterative table. -/
def rankDP (c : Causet) (j : Nat) : Nat :=
  (ranksUpTo c (j + 1)).getD j 0

/-- DP height: max of the DP table, one iterative pass. -/
def heightDP (c : Causet) : Nat :=
  (ranksUpTo c c.n).foldl (fun acc r => max acc r) 0

/-- Intervals used for `f_int`: related pairs whose interior size is at
    least `max(4, n/16)` (Python `agg_f(max(4, N // 16))`). -/
def bigIntervals (c : Causet) : List (Nat × Nat) :=
  (List.range c.n).flatMap fun i =>
    ((List.range c.n).filter fun j =>
      c.rel i j && decide (max 4 (c.n / 16) ≤ interior c i j)).map fun j => (i, j)

/-- Denominator of `f_int`: sum over big intervals of `m*(m-1)/2`,
    `m` = interior size. Python: `den += m * (m - 1) // 2`. -/
def fIntDen (c : Causet) : Nat :=
  (bigIntervals c).foldl (fun acc p => acc + interior c p.1 p.2 * (interior c p.1 p.2 - 1) / 2) 0

/-- Relations inside one interval `[i, j]`: #{(a, b) : a, b interior,
    a ≺ b}.  Python: `A[np.ix_(inside, inside)].sum()`. -/
def intervalRelCount (c : Causet) (i j : Nat) : Nat :=
  let inside := interiorList c i j
  (inside.flatMap fun a => inside.map fun b => (a, b)).countP
    fun p => c.rel p.1 p.2

/-- Numerator of `f_int`: sum over big intervals of the interior relation
    count.  Python: `num += A[np.ix_(inside, inside)].sum()`, so
    `f_int = fIntNum / fIntDen` as an exact rational. -/
def fIntNum (c : Causet) : Nat :=
  (bigIntervals c).foldl (fun acc p => acc + intervalRelCount c p.1 p.2) 0

/-- `d_int` is defined iff Python would not return NaN.  Python
    (`observables` + `d_mm`) returns NaN iff any of:
    (1) fewer than 5 qualifying intervals (`agg_f`: `cnt < 5`),
    (2) the denominator vanishes (`den == 0`),
    (3) `f_int = 0` (`d_mm(f) = NaN` for `f ≤ 0`; numerator is a count,
        so this is `fIntNum = 0` — e.g. a 3-layer poset, whose big
        intervals have antichain interiors).
    (Python also requires each counted interval to have `m ≥ 2`, implied
    by `m ≥ max(4, n/16) ≥ 4`, so `cnt` is exactly `bigIntervals.length`.)
    The pilot omitted case (3); it is included here. -/
def dIntDefined (c : Causet) : Bool :=
  decide (5 ≤ (bigIntervals c).length) && decide (0 < fIntDen c)
    && decide (0 < fIntNum c)

/-! ## The `d_int` numeric window, as rational bounds on `f_int`

Python's pass criterion (`pilot.py: pass_frac`) includes
`3.1 ≤ d_int ≤ 4.9`, where `d_int = d_mm(f_int)` inverts
`mm_f(d) = Γ(d+1)·Γ(d/2) / (2·Γ(3d/2))`, strictly decreasing on
`[1, 12]` (clamps: `f ≥ mm_f(1) = 1 ↦ 1`, `f ≤ mm_f(12) ↦ 12`;
the window `[3.1, 4.9]` is strictly inside, so clamps are inactive
near it).  By antitonicity (proved abstractly below),

  `3.1 ≤ d_int ≤ 4.9  ⟺  mm_f(4.9) ≤ f_int ≤ mm_f(3.1)`.

High-precision values (mpmath, 50 digits; external numeric certificate,
*not* proved in Lean — Gamma/monotonicity of `mm_f` are not formalized):

  `mm_f(4.9) = 0.046459296334340485…`
  `mm_f(3.1) = 0.210765845692840177…`

The computable predicates below sandwich these thresholds between
rationals with denominator `10⁹`:

  `46459296/10⁹ < mm_f(4.9) < 46459297/10⁹`   (margins 3.3e-10, 6.7e-10)
  `210765845/10⁹ < mm_f(3.1) < 210765846/10⁹` (margins 6.9e-10, 3.1e-10)

So `dIntWindowInner` (inner bounds) is *sufficient* for the Python
window and `dIntWindowOuter` (outer bounds) is *necessary*, modulo
(1) the numeric certificate above, (2) strict antitonicity of `mm_f`,
and (3) Python's bisection error (`≤ 11·2⁻⁶⁰ ≈ 10⁻¹⁷` in `d`, plus
float Gamma error ~1e-16 relative).  They can disagree with each other
only when `f_int` lies within `10⁻⁹` of a threshold (≈ `10⁻⁸` in
`d_int`); that indeterminate band is explicit, not hidden.  This is
*not* claimed to be an exact equivalence with the float computation. -/

/-- Sufficient rational form of `3.1 ≤ d_int ≤ 4.9`:
    `46459297/10⁹ ≤ fIntNum/fIntDen ≤ 210765845/10⁹`, cross-multiplied. -/
def dIntWindowInner (c : Causet) : Bool :=
  dIntDefined c
    && decide (46459297 * fIntDen c ≤ 1000000000 * fIntNum c)
    && decide (1000000000 * fIntNum c ≤ 210765845 * fIntDen c)

/-- Necessary rational form of `3.1 ≤ d_int ≤ 4.9`:
    `46459296/10⁹ ≤ fIntNum/fIntDen ≤ 210765846/10⁹`, cross-multiplied. -/
def dIntWindowOuter (c : Causet) : Bool :=
  dIntDefined c
    && decide (46459296 * fIntDen c ≤ 1000000000 * fIntNum c)
    && decide (1000000000 * fIntNum c ≤ 210765846 * fIntDen c)

/-- Panel thresholds. Height bounds are naturals; link-fraction bounds are
    rationals `num/den` compared by cross-multiplication. -/
structure Panel where
  hLo : Nat
  hHi : Nat
  lfLoNum : Nat
  lfLoDen : Nat
  lfHiNum : Nat
  lfHiDen : Nat

/-- `a/b ≤ linkCount/relCount` by cross-multiplication; requires `relCount > 0`
    (Python `link_frac` is NaN when `rel = 0`, which must reject). -/
def linkFracGe (c : Causet) (num den : Nat) : Bool :=
  decide (0 < relCount c) && decide (num * relCount c ≤ linkCount c * den)

/-- `linkCount/relCount ≤ a/b` by cross-multiplication. -/
def linkFracLe (c : Causet) (num den : Nat) : Bool :=
  decide (0 < relCount c) && decide (linkCount c * den ≤ num * relCount c)

/-- The minimal panel verdict. Finite `d_int` is mandatory:
    undefined `d_int` rejects, closing the FPR-0.71 hole by construction. -/
def panelPass (c : Causet) (p : Panel) : Bool :=
  dIntDefined c
    && decide (p.hLo ≤ height c) && decide (height c ≤ p.hHi)
    && linkFracGe c p.lfLoNum p.lfLoDen
    && linkFracLe c p.lfHiNum p.lfHiDen

/-- Panel verdict computed with the DP height (scales to `N ≥ 64`);
    proved equal to `panelPass` below. -/
def panelPassDP (c : Causet) (p : Panel) : Bool :=
  dIntDefined c
    && decide (p.hLo ≤ heightDP c) && decide (heightDP c ≤ p.hHi)
    && linkFracGe c p.lfLoNum p.lfLoDen
    && linkFracLe c p.lfHiNum p.lfHiDen

/-- Full panel including the numeric `d_int` window (inner/sufficient
    rational form), computed via the DP height. -/
def panelPassDInt (c : Causet) (p : Panel) : Bool :=
  panelPassDP c p && dIntWindowInner c

/-- Full panel with the outer/necessary rational `d_int` window. -/
def panelPassDIntOuter (c : Causet) (p : Panel) : Bool :=
  panelPassDP c p && dIntWindowOuter c

/-! ## Theorems -/

/-! ### DP rank/height equals naive rank/height -/

private theorem getD_append_left {α : Type} (l₁ l₂ : List α) (i : Nat) (d : α)
    (h : i < l₁.length) : (l₁ ++ l₂).getD i d = l₁.getD i d := by
  induction l₁ generalizing i with
  | nil => simp at h
  | cons x xs ih =>
      cases i with
      | zero => simp
      | succ i =>
          simp only [List.cons_append, List.getD_cons_succ]
          exact ih i (by simpa using h)

private theorem getD_append_length {α : Type} (l : List α) (x d : α) :
    (l ++ [x]).getD l.length d = x := by
  induction l with
  | nil => simp
  | cons _ ys ih => simp [ih]

private theorem foldl_max_congr {α : Type} (l : List α) (f g : α → Nat)
    (h : ∀ x ∈ l, f x = g x) (acc : Nat) :
    l.foldl (fun a x => max a (f x)) acc
      = l.foldl (fun a x => max a (g x)) acc := by
  induction l generalizing acc with
  | nil => simp
  | cons x xs ih =>
      simp only [List.foldl_cons]
      rw [h x (by simp)]
      exact ih (fun y hy => h y (List.mem_cons_of_mem x hy)) _

private theorem foldl_map_max {α β : Type} (l : List α) (g : α → β)
    (f : β → Nat) (acc : Nat) :
    (l.map g).foldl (fun a x => max a (f x)) acc
      = l.foldl (fun a x => max a (f (g x))) acc := by
  induction l generalizing acc with
  | nil => simp
  | cons _ xs ih => simp only [List.map_cons, List.foldl_cons]; exact ih _

private theorem attach_foldl_max {α : Type} (l : List α) (f : α → Nat)
    (acc : Nat) :
    l.attach.foldl (fun a i => max a (f i.1)) acc
      = l.foldl (fun a x => max a (f x)) acc := by
  have h := foldl_map_max l.attach Subtype.val f acc
  have hmap : l.attach.map Subtype.val = l := by
    have h2 := List.attach_map_val l id
    simp at h2 ⊢
  rw [hmap] at h
  exact h.symm

/-- The DP table has one entry per label below `k`. -/
theorem ranksUpTo_length (c : Causet) (k : Nat) :
    (ranksUpTo c k).length = k := by
  induction k with
  | zero => rfl
  | succ k ih => simp [ranksUpTo, ih]

/-- One DP step, given a correct table for labels `< k`, computes
    `rank c k`: the fold over predecessors with table lookups equals
    the naive recursive fold. -/
private theorem rank_eq_foldl_getD (c : Causet) (k : Nat) (prev : List Nat)
    (hprev : ∀ i, i < k → prev.getD i 0 = rank c i) :
    1 + ((List.range k).filter (fun i => c.rel i k)).foldl
          (fun acc i => max acc (prev.getD i 0)) 0
      = rank c k := by
  rw [rank, attach_foldl_max]
  congr 1
  apply foldl_max_congr
  intro x hx
  exact hprev x (List.mem_range.mp (List.mem_filter.mp hx).1)

/-- **DP table correctness**: entry `i` of `ranksUpTo c k` is exactly
    the naive recursive `rank c i`, for every `i < k`. -/
theorem ranksUpTo_getD (c : Causet) :
    ∀ (k i : Nat), i < k → (ranksUpTo c k).getD i 0 = rank c i := by
  intro k
  induction k with
  | zero => intro i hi; omega
  | succ k ih =>
      intro i hi
      show (ranksUpTo c k ++ [1 + ((List.range k).filter
              (fun i => c.rel i k)).foldl
              (fun acc i => max acc ((ranksUpTo c k).getD i 0)) 0]).getD i 0
            = rank c i
      by_cases hik : i < k
      · rw [getD_append_left _ _ _ _
              (by rw [ranksUpTo_length]; exact hik)]
        exact ih i hik
      · have hik' : i = k := by omega
        subst hik'
        have h := getD_append_length (ranksUpTo c i)
          (1 + ((List.range i).filter (fun j => c.rel j i)).foldl
            (fun acc j => max acc ((ranksUpTo c i).getD j 0)) 0) 0
        rw [ranksUpTo_length] at h
        exact h.trans (rank_eq_foldl_getD c i _ ih)

/-- DP table step in closed form: appends exactly `rank c k`. -/
theorem ranksUpTo_succ (c : Causet) (k : Nat) :
    ranksUpTo c (k + 1) = ranksUpTo c k ++ [rank c k] := by
  show ranksUpTo c k ++ [1 + ((List.range k).filter
          (fun i => c.rel i k)).foldl
          (fun acc i => max acc ((ranksUpTo c k).getD i 0)) 0]
        = ranksUpTo c k ++ [rank c k]
  rw [rank_eq_foldl_getD c k _ (ranksUpTo_getD c k)]

/-- **DP rank equals naive rank**, for every label. -/
theorem rankDP_eq_rank (c : Causet) (j : Nat) : rankDP c j = rank c j :=
  ranksUpTo_getD c (j + 1) j (Nat.lt_succ_self j)

/-- **DP height equals naive height.** -/
theorem heightDP_eq_height (c : Causet) : heightDP c = height c := by
  have key : ∀ (k acc : Nat),
      (ranksUpTo c k).foldl (fun a r => max a r) acc
        = (List.range k).foldl (fun a j => max a (rank c j)) acc := by
    intro k
    induction k with
    | zero => intro acc; rfl
    | succ k ih =>
        intro acc
        rw [ranksUpTo_succ, List.foldl_append, List.range_succ,
          List.foldl_append, ih acc]
        rfl
  exact key c.n 0

/-- **DP panel verdict equals naive panel verdict** — the scalable
    computation decides exactly the same predicate. -/
theorem panelPassDP_eq_panelPass (c : Causet) (p : Panel) :
    panelPassDP c p = panelPass c p := by
  simp [panelPassDP, panelPass, heightDP_eq_height]

/-- **Undefined `d_int` ⇒ panel rejects.** The mandatory-finite-`d_int`
    rule is not a convention that can be skipped; it is in the definition. -/
theorem panelPass_false_of_dInt_undefined (c : Causet) (p : Panel)
    (h : dIntDefined c = false) : panelPass c p = false := by
  simp [panelPass, h]

/-- Panel passage implies `d_int` was defined (contrapositive form). -/
theorem dIntDefined_of_panelPass (c : Causet) (p : Panel)
    (h : panelPass c p = true) : dIntDefined c = true := by
  obtain ⟨⟨⟨⟨h1, -⟩, -⟩, -⟩, -⟩ := by simpa [panelPass] using h
  exact h1

/-- Panel passage implies the height lies in the panel window. -/
theorem height_mem_of_panelPass (c : Causet) (p : Panel)
    (h : panelPass c p = true) : p.hLo ≤ height c ∧ height c ≤ p.hHi := by
  obtain ⟨⟨⟨⟨-, h1⟩, h2⟩, -⟩, -⟩ := by simpa [panelPass] using h
  exact ⟨h1, h2⟩

/-- Panel passage implies there is at least one relation
    (link fraction NaN in Python rejects here too). -/
theorem relCount_pos_of_panelPass (c : Causet) (p : Panel)
    (h : panelPass c p = true) : 0 < relCount c := by
  obtain ⟨⟨⟨⟨-, -⟩, -⟩, h4, -⟩, -⟩ := by simpa [panelPass, linkFracGe] using h
  exact h4

/-- The panel verdict is decidable / total: for every causet and panel,
    the verdict is `true` or `false` (it is a computable `Bool`). -/
theorem panelPass_total (c : Causet) (p : Panel) :
    panelPass c p = true ∨ panelPass c p = false := by
  cases panelPass c p <;> simp

/-- Rank is always at least 1. -/
theorem rank_pos (c : Causet) (j : Nat) : 1 ≤ rank c j := by
  rw [rank]; omega

/-- Height of a nonempty causet is at least 1. -/
theorem height_pos (c : Causet) (hn : 0 < c.n) : 1 ≤ height c := by
  unfold height
  have h0 : 0 ∈ List.range c.n := List.mem_range.mpr hn
  -- foldl max over a list containing 0 is ≥ rank c 0 = 1
  have key : ∀ (l : List Nat) (acc : Nat),
      rank c 0 ≤ acc ∨ 0 ∈ l →
      rank c 0 ≤ l.foldl (fun a j => max a (rank c j)) acc := by
    intro l
    induction l with
    | nil => intro acc h; simpa using h.resolve_right (by simp)
    | cons x xs ih =>
        intro acc h
        simp only [List.foldl_cons]
        apply ih
        by_cases hx : x = 0
        · left; subst hx; exact Nat.le_max_right _ _
        · rcases h with h | h
          · left; exact Nat.le_trans h (Nat.le_max_left _ _)
          · right
            cases h with
            | head => exact absurd rfl hx
            | tail _ h' => exact h'
  have h1 := key (List.range c.n) 0 (Or.inr h0)
  have hr : rank c 0 = 1 := by rw [rank]; simp
  omega

/-- Links are a subset of relations: `linkCount ≤ relCount`,
    hence link fraction (when defined) is at most 1. -/
private theorem countP_le_of_imp {α : Type} (l : List α) (p q : α → Bool)
    (h : ∀ x, p x = true → q x = true) : l.countP p ≤ l.countP q := by
  induction l with
  | nil => simp
  | cons x xs ih =>
      simp only [List.countP_cons]
      by_cases hp : p x = true
      · rw [if_pos hp, if_pos (h x hp)]; exact Nat.succ_le_succ ih
      · rw [if_neg hp]
        by_cases hq : q x = true
        · rw [if_pos hq]; exact Nat.le_succ_of_le ih
        · rw [if_neg hq]; exact ih

theorem linkCount_le_relCount (c : Causet) : linkCount c ≤ relCount c := by
  unfold linkCount relCount
  apply countP_le_of_imp
  intro p hp
  simp at hp ⊢
  exact hp.1

/-- Rank bound: `rank j ≤ j + 1` (a chain ending at `j` uses distinct
    labels `≤ j`). Strong induction on the label. -/
theorem rank_le (c : Causet) (j : Nat) : rank c j ≤ j + 1 := by
  induction j using Nat.strongRecOn with
  | _ j ih =>
      rw [rank]
      have hfold : ∀ (l : List {x // x ∈ (List.range j).filter (fun i => c.rel i j)})
          (acc : Nat), acc ≤ j →
          l.foldl (fun a i => max a (rank c i.1)) acc ≤ j := by
        intro l
        induction l with
        | nil => intro acc hacc; simpa using hacc
        | cons x xs ihl =>
            intro acc hacc
            simp only [List.foldl_cons]
            apply ihl
            have hx : x.1 < j :=
              List.mem_range.mp (List.mem_filter.mp x.2).1
            have hr := ih x.1 hx
            omega
      have := hfold ((List.range j).filter (fun i => c.rel i j)).attach 0 (Nat.zero_le j)
      omega

/-- Height bound: `height ≤ n`. -/
theorem height_le (c : Causet) : height c ≤ c.n := by
  unfold height
  have key : ∀ (l : List Nat) (acc : Nat),
      acc ≤ c.n → (∀ j ∈ l, j < c.n) →
      l.foldl (fun a j => max a (rank c j)) acc ≤ c.n := by
    intro l
    induction l with
    | nil => intro acc hacc _; simpa using hacc
    | cons x xs ih =>
        intro acc hacc hmem
        simp only [List.foldl_cons]
        apply ih
        · have hx := hmem x (by simp)
          have hr := rank_le c x
          omega
        · intro j hj; exact hmem j (List.mem_cons_of_mem x hj)
  exact key (List.range c.n) 0 (Nat.zero_le _) (fun j hj => List.mem_range.mp hj)

/-! ### `d_int` definedness and numeric window -/

/-- Exact characterization of `d_int` definedness, matching Python's
    three NaN conditions (interval count, denominator, `f_int = 0`). -/
theorem dIntDefined_iff (c : Causet) :
    dIntDefined c = true ↔
      5 ≤ (bigIntervals c).length ∧ 0 < fIntDen c ∧ 0 < fIntNum c := by
  simp [dIntDefined, and_assoc]

/-- Cross-multiplied characterization of the inner window predicate. -/
theorem dIntWindowInner_iff (c : Causet) :
    dIntWindowInner c = true ↔
      dIntDefined c = true
        ∧ 46459297 * fIntDen c ≤ 1000000000 * fIntNum c
        ∧ 1000000000 * fIntNum c ≤ 210765845 * fIntDen c := by
  simp [dIntWindowInner, and_assoc]

/-- Cross-multiplied characterization of the outer window predicate. -/
theorem dIntWindowOuter_iff (c : Causet) :
    dIntWindowOuter c = true ↔
      dIntDefined c = true
        ∧ 46459296 * fIntDen c ≤ 1000000000 * fIntNum c
        ∧ 1000000000 * fIntNum c ≤ 210765846 * fIntDen c := by
  simp [dIntWindowOuter, and_assoc]

/-- Inner window ⇒ `d_int` defined (in particular `f_int > 0`). -/
theorem dIntDefined_of_dIntWindowInner (c : Causet)
    (h : dIntWindowInner c = true) : dIntDefined c = true :=
  ((dIntWindowInner_iff c).mp h).1

/-- **Inner ⇒ outer**: the sufficient rational window is contained in
    the necessary one.  The gap between them is the explicit
    `10⁻⁹`-wide indeterminate band in `f_int` around each threshold. -/
theorem dIntWindowOuter_of_inner (c : Causet)
    (h : dIntWindowInner c = true) : dIntWindowOuter c = true := by
  obtain ⟨hdef, h1, h2⟩ := (dIntWindowInner_iff c).mp h
  rw [dIntWindowOuter_iff]
  exact ⟨hdef, by omega, by omega⟩

/-- Contrapositive: failing the outer window ⇒ failing the inner. -/
theorem dIntWindowInner_false_of_outer_false (c : Causet)
    (h : dIntWindowOuter c = false) : dIntWindowInner c = false := by
  cases hi : dIntWindowInner c with
  | false => rfl
  | true => rw [dIntWindowOuter_of_inner c hi] at h; exact absurd h (by simp)

/-- Full panel (with inner `d_int` window) ⇒ base panel. -/
theorem panelPass_of_panelPassDInt (c : Causet) (p : Panel)
    (h : panelPassDInt c p = true) : panelPass c p = true := by
  have hdp : panelPassDP c p = true :=
    (by simpa [panelPassDInt] using h : panelPassDP c p = true ∧ _).1
  rw [panelPassDP_eq_panelPass] at hdp
  exact hdp

/-- Full panel ⇒ inner `d_int` window holds. -/
theorem dIntWindowInner_of_panelPassDInt (c : Causet) (p : Panel)
    (h : panelPassDInt c p = true) : dIntWindowInner c = true :=
  (by simpa [panelPassDInt] using h : _ ∧ dIntWindowInner c = true).2

/-- Full panel with inner window ⇒ full panel with outer window. -/
theorem panelPassDIntOuter_of_panelPassDInt (c : Causet) (p : Panel)
    (h : panelPassDInt c p = true) : panelPassDIntOuter c p = true := by
  obtain ⟨hdp, hwin⟩ : panelPassDP c p = true ∧ dIntWindowInner c = true := by
    simpa [panelPassDInt] using h
  simp [panelPassDIntOuter, hdp, dIntWindowOuter_of_inner c hwin]

/-- Undefined `d_int` ⇒ full panel rejects (window form included). -/
theorem panelPassDInt_false_of_dInt_undefined (c : Causet) (p : Panel)
    (h : dIntDefined c = false) : panelPassDInt c p = false := by
  have hwin : dIntWindowInner c = false := by simp [dIntWindowInner, h]
  simp [panelPassDInt, hwin]

/-- DP rank bound, transported from `rank_le`. -/
theorem rankDP_le (c : Causet) (j : Nat) : rankDP c j ≤ j + 1 := by
  rw [rankDP_eq_rank]; exact rank_le c j

/-- DP height bound, transported from `height_le`. -/
theorem heightDP_le (c : Causet) : heightDP c ≤ c.n := by
  rw [heightDP_eq_height]; exact height_le c

end Causet

/-- **Abstract antitone window equivalence.**  For a strictly antitone
    map `F` on any ordered type (order axioms as hypotheses, since Lean
    core has no `LinearOrder`; they hold for `ℝ`), and `f = F d`:

      `lo ≤ d ∧ d ≤ hi  ⟺  F hi ≤ f ∧ f ≤ F lo`.

    Instantiated with `F = mm_f`, `d = d_int`, `f = f_int`,
    `lo = 3.1`, `hi = 4.9`, this is exactly the conversion of the
    Python window `3.1 ≤ d_int ≤ 4.9` into
    `mm_f(4.9) ≤ f_int ≤ mm_f(3.1)`.  What Lean does *not* prove here:
    that the actual `mm_f` (Gamma ratio) is strictly antitone, that
    Python's bisection `d_mm` is its exact inverse, and the numeric
    values of `mm_f(3.1)`, `mm_f(4.9)` — those are the external
    certificates documented at `dIntWindowInner`, with the resulting
    `10⁻⁹` indeterminate band made explicit. -/
theorem window_iff_of_strict_antitone {α : Type} [LE α] [LT α]
    (le_refl : ∀ x : α, x ≤ x)
    (le_of_lt : ∀ {x y : α}, x < y → x ≤ y)
    (eq_or_lt_of_le : ∀ {x y : α}, x ≤ y → x = y ∨ x < y)
    (le_of_not_gt : ∀ {x y : α}, ¬ y < x → x ≤ y)
    (not_le_of_gt : ∀ {x y : α}, y < x → ¬ x ≤ y)
    {F : α → α} (hF : ∀ x y : α, x < y → F y < F x)
    {d f lo hi : α} (hfd : F d = f) :
    (lo ≤ d ∧ d ≤ hi) ↔ (F hi ≤ f ∧ f ≤ F lo) := by
  constructor
  · rintro ⟨h1, h2⟩
    constructor
    · rcases eq_or_lt_of_le h2 with rfl | hlt
      · rw [hfd]; exact le_refl f
      · exact le_of_lt (hfd ▸ hF d hi hlt)
    · rcases eq_or_lt_of_le h1 with rfl | hlt
      · rw [hfd]; exact le_refl f
      · exact le_of_lt (hfd ▸ hF lo d hlt)
  · rintro ⟨h1, h2⟩
    constructor
    · apply le_of_not_gt
      intro h
      have hlt := hF d lo h
      rw [hfd] at hlt
      exact absurd h2 (not_le_of_gt hlt)
    · apply le_of_not_gt
      intro h
      have hlt := hF hi d h
      rw [hfd] at hlt
      exact absurd h1 (not_le_of_gt hlt)

end Screener
