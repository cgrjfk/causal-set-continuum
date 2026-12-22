> **WITHDRAWN (2026-12-22 kernel correction):** this draft predates the
> corrected addable kernel; its dynamical/PT numbers are withdrawn.
> Use `paper-ijmpa-revised-v2/`, `fix-run/`, and `revised-run/` instead.

# arXiv Metadata Draft (not submitted; author's decision required)

Prepared: 2026-12-13 (Asia/Shanghai). Companion to
submission-package-draft.md.

## Pre-submission Technical Final Check (2026-12-13; local check of main-revtex.tex)

- The abstract is approximately 416 words; the main text contains no
  TODO/FIXME/placeholders.
- There are 40 citation keys, corresponding one-to-one with the 40 bibitem
  entries in thebibliography, with no dangling citations and no uncited
  entries.
- The 5 figures (figA/figB/figC/figDE/figPT) are referenced by paths that
  correspond completely to the files under figures/.
- No cross-reference points to a missing label.
- The repository still has no LICENSE / CITATION file (see item 5 of the
  decision checklist in the submission package).

## ⚠ arXiv Endorsement — a Real Threshold for an Independent Author

arXiv tightened its policy effective 2026-01-21: an institutional email
address alone no longer constitutes endorsement eligibility. Automatic
endorsement now requires both "an institutional email address + an accepted
arXiv paper in the same endorsement domain"; otherwise, personal
endorsement by an established arXiv author in the field is required, and
arXiv staff cannot provide endorsement or grant an exemption. The
manuscript lists the affiliation as Independent Researcher and the email
address as a Gmail address; if this is the first arXiv submission (gr-qc),
it will most likely be necessary first to find an endorser in the gr-qc
field — this is the step whose timing is least controllable, and it is
advisable to start it first if the arXiv route is chosen. Submission to
PRD itself does not depend on arXiv endorsement.
Sources: https://blog.arxiv.org/2026/01/21/attention-authors-updated-endorsement-policy/
         https://info.arxiv.org/help/endorsement.html

## Metadata (ready to paste; categories are suggestions, for the author to decide)

Title: Target-Blind Continuum Emergence in Causal Set Quantum Gravity: A Falsifiable Phase, Crossover, and Renormalization-Group Program
Authors: Guorui Chen
Primary category (suggested): gr-qc
Cross-list (suggested, optional): hep-th
Comments (suggested): 19 pages, 5 figures. Code, preregistered protocol, and data: https://github.com/cgrjfk/causal-set-continuum
Report number: (none)
Journal reference: (to be filled in after submission)
License: to be selected in the arXiv form at submission (separate from the repository LICENSE; both require the author's choice)

## Abstract (plain-text version, extracted from main-revtex.tex)

The central unresolved dynamical problem in causal set quantum gravity is to determine whether
a quantum ensemble of locally finite partially ordered sets possesses a controlled infrared regime
that can be interpreted as a macroscopic spacetime. Recent analytic work establishes an important
constraint: the entropically dominant layered sector is strongly suppressed by the causal-set
Einstein-Hilbert action in the relevant Lorentzian path sum. This result, however, does not imply
the existence of a four-dimensional continuum, nor does it identify the infrared dynamics of the
surviving ensemble. We formulate continuum emergence as a target-blind inference problem. The
protocol deliberately does not assume a four-dimensional infrared dimension, a second-order phase
transition, Euclidean-Lorentzian continuity, or Einstein dynamics. Instead, it permits four
logically distinct emergence mechanisms: continuous transition, first-order transition, smooth
crossover, and renormalization-group fixed-point attraction without a conventional thermodynamic
singularity. Intrinsic order-theoretic observables are calibrated on independently generated
faithful sprinklings and are used for candidate discovery. Embeddings and Einstein equations are
excluded from candidate selection. Coarse-graining is treated as an explicit renormalization map,
and universality is tested under independent microscopic deformations. A positive-weight
Euclideanized ensemble is treated only as a computational laboratory; its continuation to the
Lorentzian theory is promoted to an explicit phase-space test.

We also report an executed pilot benchmark of the protocol. Sprinkling calibration recovers the
input dimension accurately (at $N=1024$, Myrheim-Meyer estimates $2.004$, $2.993$, and $3.996$ for
true $d=2,3,4$), and layered negative controls are cleanly separated from sprinklings. In a
two-dimensional Benincasa-Dowker-Glaser Euclideanized scan, however, chains at $\beta\ge 0.2$ are
severely metastable and unequilibrated, with initialization-dependent ordering fractions differing
by up to $0.52$; no $\beta$ point is retained by the preregistered candidate rule. A
parallel-tempering follow-up with the identical model and moves likewise fails to equilibrate
$\beta\ge0.3$ (maximum initialization disagreement again $0.52$), despite swap acceptance of
$0.73$-$0.91$ and zero walker round trips from the crystallized branch: the barrier is in
configuration space, not in the $\beta$ ladder. Branch thermodynamic integration indicates that
the crystallized branch has far lower free energy ($\Delta\log Z/N$ up to $+19.5$ at
$\beta=0.8$), with a transition front near $\beta\approx0.14$-$0.16$; this is compatible with
first-order-like crystallization but does not measure a transition order. The pilot
therefore validates the measurement pipeline and quantifies metastability, but provides no evidence
for a continuum limit, a renormalization-group fixed point, Lorentzian robustness, universality, or
Einstein dynamics. Its value is methodological: it converts continuum-emergence claims into
falsifiable empirical hypotheses and identifies the measure, action convention, enhanced sampling,
and blocking-map issues that must be resolved before a production claim can be made.
