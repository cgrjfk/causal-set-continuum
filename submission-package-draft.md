> **WITHDRAWN (2026-12-22 kernel correction):** this draft predates the
> corrected addable kernel; its dynamical/PT numbers are withdrawn.
> Use `paper-ijmpa-revised-v2/`, `fix-run/`, and `revised-run/` instead.

# Submission Package Draft (not submitted; author's decision required)

Updated: 2026-12-13 (Asia/Shanghai). This version incorporates the
parallel-tempering (PT) results and the public-repository status and
supersedes the earlier version of 2026-12-12, from before the PT run and
repository were completed that evening.

Paper: *Target-Blind Continuum Emergence in Causal Set Quantum Gravity: A Falsifiable Phase, Crossover, and Renormalization-Group Program*
Author (as listed in the manuscript): Guorui Chen, Independent Researcher, hjk256379@gmail.com
Current manuscript: `paper-revised/main-revtex.tex` / `main-revtex.pdf` (REVTeX
two-column, 19 pages, including the redrawn 5 figures and 40 references);
single-column version `main.tex` / `main.pdf` (29 pages).
Public repository: https://github.com/cgrjfk/causal-set-continuum
(source code, both PDF versions, the 5 figures, and the benchmark and PT
code and data have all been uploaded; it compiles directly from a clone)

## Cover Letter Draft (in English, for use when submitting to PRD; change the heading for another journal)

Dear Editors,

Please consider our manuscript, "Target-Blind Continuum Emergence in Causal
Set Quantum Gravity: A Falsifiable Phase, Crossover, and
Renormalization-Group Program," for publication in Physical Review D.

Whether a quantum ensemble of causal sets possesses a controlled infrared
regime interpretable as a macroscopic spacetime remains open. Suppression of
the entropically dominant layered sector does not by itself establish a
four-dimensional continuum. This manuscript formulates continuum emergence
as a target-blind inference problem: it does not presuppose four dimensions,
a second-order transition, Euclidean–Lorentzian continuity, or Einstein
dynamics, and it separates candidate discovery (intrinsic observables
calibrated on faithful sprinklings, with layered negative controls) from
out-of-sample validation.

The manuscript also reports an executed pilot benchmark of the proposed
protocol, including a parallel-tempering follow-up. Sprinkling calibration
recovers the input dimension accurately (at N=1024, Myrheim–Meyer estimates
2.004, 2.993, and 3.996 for true d=2, 3, 4), and layered controls are
cleanly separated. In the two-dimensional BDG Euclideanized dynamical scan,
however, chains at beta >= 0.2 are severely metastable and unequilibrated
(initialization-dependent ordering fractions differing by up to 0.52), and
no beta point is retained by the preregistered candidate rule.
Parallel tempering with the identical model and moves likewise fails to
equilibrate beta >= 0.3 (maximum initialization disagreement again 0.52),
despite swap acceptance of 0.73–0.91 and zero walker round trips from the
crystallized branch: the barrier is in configuration space, not in the beta
ladder. Branch thermodynamic integration indicates that the crystallized
branch has far lower free energy (Delta log Z / N up to +19.5 at beta=0.8),
with a transition front near beta ≈ 0.14–0.16; this is compatible with
first-order-like crystallization but does not measure a transition order.
We therefore claim no continuum limit, renormalization-group fixed point,
Lorentzian robustness, universality, or Einstein dynamics. The contribution
is methodological: a falsifiable protocol, a validated measurement pipeline,
and a quantified sampling barrier that identifies the measure, action
convention, enhanced sampling (umbrella/Wang–Landau or nonlocal moves), and
blocking-map issues a production study must resolve first.

Code, the preregistered protocol, per-chain data, and figures are publicly
available at https://github.com/cgrjfk/causal-set-continuum.

The manuscript is original, is not under consideration elsewhere
[CONFIRM BEFORE SUBMITTING], and all authors approve its submission
[CONFIRM BEFORE SUBMITTING].

Sincerely,
Guorui Chen
Independent Researcher
hjk256379@gmail.com

## Resolved (from the earlier checklist; now completed)

- Parallel tempering: run to completion and integrated into the paper
  (β≥0.3 still not equilibrated; barrier quantified; see above).
- Data availability: the repository has been created and fully uploaded,
  and the repository link has been written into the data availability
  statement.
- References: expanded to 40, all cited in the main text; the entry for
  Meyer's 1988 MIT Ph.D. thesis was rechecked on 2026-12-13. The reference
  list of the Springer-published causal-set review lists "D. Meyer, The
  Dimension of Causal Sets, Ph.D. thesis, Massachusetts Institute of
  Technology, 1988", consistent with the manuscript entry (a few informal
  pages give 1989; that was not adopted).
- Layout and figures: REVTeX two-column, 19 pages; the 5 figures have been
  redrawn from the original data.

## Matters Still Requiring the Author's Decision Before Submission (not decided on the author's behalf)

1. Motivation for the measure: whether the uniform measure over natural
   labelings is indeed the theory to be studied; if not, the measure and
   its justification must be changed and the runs repeated.
2. BDG convention: whether the main result uses 2D or 4D, and the Wick
   rotation argument for the sign in exp(+βS).
3. Positioning: submit directly as "program + pilot negative result +
   barrier quantification", or first implement umbrella/Wang–Landau
   sampling and then submit.
4. Target journal: whether it is definitely PRD (the REVTeX version is
   ready); final check of abstract length, figure captions, and
   references against the journal's requirements.
5. Repository LICENSE: the repository does not yet have a LICENSE file; it
   must be added once the author has chosen one (CITATION is optional).
6. Author information: whether Independent Researcher and the email
   address are entered in the target journal's format; and confirmation of
   the two [CONFIRM BEFORE SUBMITTING] items in the cover letter.
