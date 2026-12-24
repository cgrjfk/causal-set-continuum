# Response to reviewer — The Protocol as Code (revision 2026-12-24)

We thank the reviewer for the sharp central question — whether we proved
the research protocol hard to violate or only a program interface hard to
violate. The honest answer is the second, and the revision is organized
around that distinction. All eight points are adopted; none is rebutted.
Manuscript: 7 → 11 pages. No numbers were changed to look better; two
new checks (exhaustive small-N agreement, threshold certificates) were run
and are reported with their limitations.

## 1. Core claim narrowed (highest priority)

- Subtitle added: "Data-role separation and threshold freezing enforced at
  the public module boundary."
- Abstract first sentences now state the precise claim and explicitly deny
  the broader one (type system cannot verify honest labelling, calibration
  soundness, or physical conclusions).
- Introduction §1.1 "What exactly is guaranteed" added; conclusion and
  discussion rewritten to the same convention. Every occurrence of "enforced"
  now refers to layer 1 (public interface) only, and the text says so.
- §3.1 now states plainly that a constant calibration procedure
  typechecks: the guarantee is that the procedure was applied to
  calibration data only, not that it was a good procedure or chosen
  without target knowledge.

## 2. `private` guarantee split into three layers

New §1.1 defines: (1) public-interface guarantee, (2) trusted
implementation boundary (module-internal code, `declare*` labelling;
editing the module is possible but visible in version control),
(3) empirical integrity (disjointness, independence, calibration quality).
Abstract, introduction, §3.2, §5 (limits, reorganized by layer), and
conclusion all use this split. The reviewer's test question — what if the
researcher modifies Protocol.lean or the labelling functions? — is
answered explicitly: not prevented, but loud rather than silent.

## 3. target-blind scope made strict

§1.1 lists formalized (role isolation, freezing interface, screener
rules) / not formalized (parameter-grid pre-registration, labelling
honesty, calibration quality) / outside formalized conclusions (physical
correctness). Discussion names grid pre-registration as the largest
remaining target-blindness gap and the top extension.

## 4. Zero-event theorem vs application separated

§3.3 split into "The theorem" (independence enters as the hypothesis
(1−p)^B itself; Lean proves nothing about real data streams) and "The
application" (block independence is empirical: companion execution study
τ ≈ 37–72 sweeps at N=128, block length L=500 ≫ τ, per-size bound
1.3×10⁻²; residual correlation would shrink effective B and weaken the
bound; Lean neither detects nor corrects that).

## 5. Typesetting residue and consistency

- The §4 sentence the reviewer flagged ("worth (N) one paragraph") was a
  rendering artifact of "is worth one paragraph here" in the source; the
  sentence has been rewritten regardless, and the full text re-checked.
- Theorem-count wording made explicit everywhere: 55 new theorems
  (41 public + 14 private; 36 screener + 19 protocol) in this paper;
  sampler's 122 belong to companion paper 2 and are not counted here
  (abstract, §3 preamble, Table 1 caption, §4).
- 36/19 counts verified against the repository files (grep: Screener.lean
  36 theorems/620 lines, Protocol.lean 19/596, sorry = 0).
- 78-configuration suite is fixed-seed and included with the code;
  regenerability stated in §2.4/§4/Declarations.

## 6. Companion-manuscript boundaries

Table 1 added: each paper's contribution, status, and what is first
reported there. Introduction and Declarations state this paper's
independent contribution (role-constraint formalization, screener
formalization, violation rejection, f_int=0 bug) and explicitly that it
is not another report of KR dominance.

## 7. Exhaustive small-N agreement (new work)

New §2.4 second half. All naturally labelled posets N≤7 enumerated
(N=2..7: 2, 7, 40, 357, 4,824, 96,428; total 101,659 including N=1) and
Lean vs Python compared on every configuration: height, relation count,
link count, dIntDefined, fIntNum, fIntDen, panel verdict.
Result: 0 mismatches, 100% agreement, ≈49 s total. Lean side evaluated in
batch via DP definitions (proved equal to naive ones; naive also output
and agrees 101,659/101,659). Script `exhaustive_check.py` +
`exhaustive_results.json` included with the code; CI wiring described as
one additional job step (workflow change pending author approval, not
yet enabled — stated as such).
Honest caveat stated in the paper: at N≤7, d_int is undefined everywhere
(no configuration has ≥5 intervals of interior ≥4), so the exhaustive
check validates counting observables, f_int numerator/denominator
(denominator >0 on 3,031 configurations), and the definedness mechanism;
window numerics rest on certificates + the 78-configuration suite.
Claims (a) internal properties proved / (b) tested agreement /
(c) universal equivalence are explicitly distinguished; (c) is not claimed.

## 8. External numerical certificates (new work)

New §4.1. certificates.py + certificates.json included: mpmath 80-digit
working precision (cross-checked at 50 digits), rational brackets parsed
from Screener.lean itself (not hard-coded), containment verified with
margins 3.1–6.9×10⁻¹⁰ on the four sides, uncertainty band 10⁻⁹ in f_int
per side. Strict antitonicity of mm_f stated as external mathematical
fact; grid check of analytic log-derivative (negative on [1,12], max
−0.61) reported as numerical evidence, explicitly not a proof. Lean
proves interval-decision logic given antitone mm_f and containing
brackets; it proves nothing about the external numbers.

## References (TODO-verify resolved)

- Lean 4 CADE 28 entry verified against Springer/DBLP: LNCS 12699,
  pp. 625–635, 2021; DOI added. Draft was correct.
- Discussion sentence corrected per fit: "type systems for enforcing
  data-flow discipline are standard in software verification" now cites
  Volpano–Irvine–Smith 1996 (J. Comput. Secur. 4(2/3), 167–188) and
  Sabelfeld–Myers 2003 (IEEE JSAC 21(1), 5–19), both verified; dependent
  types positioned as playing that role here, not claimed as the standard
  tool of that literature. (Author order follows DBLP; end page 188 per
  DBLP, some secondary citations give 187 — DOI included for location.)

## Remaining TODO

- sn-jnl submission-format conversion not done; submission timing is the
  author's decision.
- Exhaustive check not yet wired into CI (one job step; awaiting author
  approval for the workflow change).
- mm_f antitonicity/brackets inside Lean (Mathlib) remains future work,
  as stated in the paper.

---

# Round 2 response (2026-12-24 evening)

Reviewer judgement: Major Revision -> close to Minor Revision. Five
closing items, all done:

1. **Exhaustive count.** 101,659 was correct but the listing omitted
   N=1. Section 2.4 now lists N=1,...,7: 1, 2, 7, 40, 357, 4,824,
   96,428 = 101,659. Abstract already said N<=7; consistent.
2. **Entropy-gap formula.** Source was 0.105*binom(N,2) ~ 853, correct
   but easy to misread in rendering. Now written explicitly as
   0.105*N(N-1)/2 (~853 at N=128; 0.105*128*127/2 = 853.44).
3. **Typesetting residue.** Full PDF re-rendered and checked page by
   page (pdftotext + page images); the Section 4 sentence renders
   cleanly, no stray characters; sub/superscripts, fractions checked.
   Clean rebuild (aux deleted, three pdflatex passes), 11 pages,
   0 undefined references; logs saved (compile-pass*.log).
4. **Exhaustive check in CI.** Script made self-contained for a clean
   checkout: reference observables vendored verbatim into
   reference_observables.py (identity-checked against the pilot
   implementation on 300 random transitive configurations, 0
   differences), Lean binary located via PATH/elan fallback, exit code
   nonzero on any mismatch. Simulated clean-environment run (only
   lean-protocol files copied): 101,659 configurations, 0 mismatches,
   51.8 s wall, exit 0 (exhaustive_ci_sim.log). Workflow step to be
   added by the author; paper text updated to state CI runs it.
5. **Number consistency re-verified against code.** Screener 620 lines
   36 theorems (29+7), Protocol 596 lines 19 (12+7), total 55 /
   1,216 lines, sorry 0; 78/78 sample agreement; 101,659 exhaustive;
   unlabelled figures 853 / ~21 / log(128!) = 496.4.

## Round 3 (final verification before submission packaging)

1. **Draft marking removed.** "Draft --- not for citation" and the
   title-candidate header comments removed; Table 1 status updated.
2. **External numerical certificates.** Re-ran certificates.py: output
   JSON byte-identical to the archived one; rational brackets parsed
   from Screener.lean match the JSON item by item; sandwich containment
   holds; four margins 3.07--6.93e-10. Bandwidth wording corrected from
   <1e-9 to <=1e-9 (the inner--outer gap is exactly 1e-9).
3. **Innovation positioning.** Abstract and Discussion now state
   explicitly: application of established formal-methods ideas to a
   concrete protocol, not a new type system or information-flow theory.
4. **Number consistency.** All locally checkable numbers re-verified
   against code/data (36/19/55 theorems, 620/596/1,216 lines, 78/78,
   101,659, 853/496, axiom dependencies); companion/CI-sourced numbers
   remain attributed as such.
5. **Submission package.** sn-jnl version prepared (15 pages; article
   version 13 pages; abstract 232 words by whitespace tokenisation of
   the rendered text, standalone symbols not counted), cover letter
   with three-companion overlap disclosure, zip independently
   compile-verified. Not submitted.

## Round 4 (audit fixes, 2026-12-24)

Violation count unified to six everywhere (Section 3.2 lists six;
abstracts, conclusions, cover letter, and the Chinese outline now say
six). Figure 2: red crosses placed on their own red dashed arrows,
grey arrows explained in the legend and caption, and direct-routing
qualifiers added in the figure and caption. Inner--outer gap wording
unified to <=1e-9; Algorithm 1 now states the qualifying-interval
threshold (interior >= max(4,N/16)) and aligns height/heightDP wording.
Clean three-pass builds: article 13 pages, submission 15 pages,
0 overfull, 0 undefined. Scientific claims unchanged; the residual
delta+cases extraction disclosure stands.
