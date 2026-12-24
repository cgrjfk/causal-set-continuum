# Audit Report — Merged Lean Pipeline Manuscript

> **Historical snapshot (2026-12-24), updated after repository audit.**
> This report records the audit trail as it happened; page counts, commit
> citations, and sync status below describe the state at each stage and
> are superseded where they conflict with `submission-checklist.md`.
> Current state: submission 32 pages / article 26 pages; Amani's
> independent recheck is complete and its findings are fixed; checked
> Lean code is pinned at `0a51350` (Lean CI run #10 passed; the earlier
> `3be5492` pin had a red CI run #9 from a comment-grep false positive);
> predecessor directories `paper-lean-kernel/` and `paper-protocol/` have
> been removed from the repository (history retained in git); the
> framing sentence was added to the introduction and cover letter after
> this audit. Zip hashes below identify the package versions audited at
> the time, not the current package.

Date: 2026-12-24. Scope: format and content detection of the merged
manuscript in this directory. Sources (read-only, unmodified):
paper 2 `lean-kernel-paper-2026-12-24/main-lean.tex` (27 pp) and
paper 4 `preprint-protocol-2026-12-24/submission-epjp/main.tex` (15 pp).
Initially nothing was pushed or submitted; later on 2026-12-24 the package was synced to GitHub paper-lean-pipeline/ (e81f0b1 text, 3be5492 PDFs/figures), the Data Availability commit was updated to 3be5492, both PDFs recompiled clean at 32/27 pages, and Amani was asked to recheck from the repository.

## Verdict

Submission version is complete and internally consistent: 32 pages
(target 28–32), abstract 223 whitespace tokens (limit 250), clean
three-pass compile, independently recompiled from the submission zip.
Remaining blockers are decisions, not defects: submission timing
relative to main manuscript EPJP-D-26-09505 and Amani recheck outcome.
Data Availability commit updated to 3be5492 after GitHub sync.

## Pages, abstract, compile log

- `main.pdf` (sn-jnl, sn-mathphys-num): **32 pages**, A4.
- `main-article.pdf` (article class reading copy): **26 pages**.
- Abstract: **223 whitespace tokens**; no theorem counts in title or
  abstract.
- Both documents compiled three passes with TinyTeX pdflatex:
  **0 overfull boxes, 0 undefined references/citations, 0 LaTeX/pdfTeX
  warnings** in final logs. (An initial duplicate-destination hyperref
  warning set was fixed with `hypertexnames=false`; an initial 61.7pt
  overfull trust-boundary table was fixed by narrowing columns.)
- Labels: 47, no duplicates; all `\ref` targets resolve (the kernel
  listing label is set via listings `label=`).
- Visual checks performed: title/abstract page, architecture figure and
  trust-boundary table, sampler main-theorems page, audit page,
  conclusion/declarations page, last references page, plus a full
  32-page contact sheet. No orphaned floats or large white gaps beyond
  normal float placement; sn-jnl title-page half-page is template
  behaviour.
- Fonts: body fonts embedded Type 1/CID; figure PDFs contain DejaVu
  Type 3 fonts inherited from the predecessor figures (pipeline figure
  regenerated with `pdf.fonttype=42`). If Editorial Manager objects,
  regenerate dataflow/bias figures with Type 1 fonts; not expected to
  block submission.

## Figures and algorithms

- 3 figures included: `fig-pipeline.pdf` (regenerated for the merged
  paper: footer now reads "Component theorem counts (20 + 122 + 36);
  arrows are data flow, not a composition theorem", replacing the stale
  "56 new theorems / sampler belongs to companion" text),
  `fig-dataflow.pdf` (legal flows, direct violations, amber residual
  delta+cases route), `fig-bias.pdf` (0.423 vs 0.752, bias growth).
  Captions state no end-to-end composition proof.
- Sampler verification-chain figure and beta-scan figure were dropped
  (duplicated the graded correspondence table / furthest from the
  formalisation line); Wang–Landau beta_c material dropped with them.
- 6 tables (trust boundary, protocol scope, violations, screener
  validation, sampler definitions, graded correspondence), 1 algorithm
  float (screener panel, algpseudocode), 1 listings kernel specification.
  Algorithm package verified present in TinyTeX and compiled in place.

## Numbers and theorem counts

Cross-checked against both sources; no number strengthened:
0.423 vs 0.752 (N=7, beta=0); bias 0.094/0.235/0.287/0.329;
detailed-balance residual ≤7×10⁻¹⁸; C matrix observed
max|ΔP|=2.220×10⁻¹⁶, bound ≤2.3×10⁻¹⁶, N=3..7, beta∈{0,0.3,0.8},
negative control 0.275 (source precision; brief's 0.2750 not adopted);
78/78 sampled and 101,659 exhaustive (N=1..7) screener agreement;
six direct violations; p≤3/B under explicit independence hypothesis;
FPR 0.71→≤0.10; threshold brackets denominator 10⁹, uncertainty ≤10⁻⁹.
Theorem counts 122 (50+45+27) and 36+20=56 appear only in the pipeline
figure, one sampler reproducibility note, and the appendix inventory —
not in title/abstract/cover-letter selling points. Line counts 2,496
and 1,298 in appendix only.

## Honest boundaries (all retained, none strengthened)

- No end-to-end composition theorem; components + empirical links only
  (abstract, Fig. 1 caption, trust table, audit §6, conclusion).
- Exact-oracle vacuity for irrational acceptance; approximate-oracle
  bound conditional, epsilon not instantiated for C floating-point exp,
  one-step bound does not control stationary distance.
- Production C code, RNG, floating point, mixing time, finite-time
  convergence unproved; irreducibility/aperiodicity at witness strength.
- Protocol prevents direct typed routing/ordinary misuse only;
  delta+cases residual extraction, constant/trivial calibration, oracle
  then human choice, public panelPass, trusted declare* labelling,
  disjointness, calibration quality, scan pre-registration all disclosed;
  no noninterference theorem claimed.
- Screener external certificates (mm_f antitonicity, threshold brackets)
  not proved in Lean; N≤7 exhaustive check has d_int everywhere
  undefined and does not exercise the acceptance region.

## Cross-paper status

- Main manuscript EPJP-D-26-09505: stated under review at EPJ Plus
  (intro, declarations, reference [6], cover letter). Verify on
  submission day.
- Screening manuscript: stated only as submission package prepared, no
  manuscript number claimed (intro, declarations, cover letter).
- Merged manuscript: unsubmitted; declarations and cover letter state it
  replaces the separate paper 2/4 plans, neither predecessor submitted
  or published, no duplicate publication.
- Author Guorui Chen, Independent Researcher, China,
  hjk256379@gmail.com, ORCID 0009-0009-8221-1963 throughout.
  Declarations complete: funding, competing interests, contributions,
  companion relationship, data/code availability, AI disclosure
  (ChatGPT companion drafting + Muse formalisation/drafting/merging),
  acknowledgments, author identification.

## References

21 references, all actually cited, ordered by first citation, no
invented entries. Merged from 29 deduplicated source entries; 9 dropped
as uncited after cuts (brightwellwinkler1991, bubleydyer1999,
cunningham2020, ferguson, glaseretal, glaserreview2023,
rideoutsorkin, surya2d, wanglandau). Sorkin 2005 deduplicated to
`sorkindiscrete`; lean4 DOI merged from protocol source; companion
entry tail referencing predecessor section removed. Entries without
titles in the sources were not completed from outside knowledge.

## Zip independent compile

`lean-pipeline-submission.zip` (12 files: main.tex/pdf,
main-article.tex/pdf, 3 figures, sn-jnl.cls, sn-mathphys-num.bst,
cover-letter.md, submission-checklist.md, make_figures.py),
sha256 0267e0dc63f3604c0bd1d62901d4088744521f758d3a75ebf9a55cc7c1b63b6f.
Unzipped to a clean directory and both documents recompiled three
passes: main 32 pages clean, main-article 26 pages clean.

## What was cut in the merge

42 predecessor pages → 32. Cut: duplicate introductions/declarations,
companion-boundary table, sampler related-work section (compressed to
one paragraph), beta-scan/Wang–Landau section and figure, full theorem
name inventory (grouped appendix inventory instead), expanded proofs
appendix, notation table, unlabelled-measure estimate paragraph,
theorem-count selling points. Retained: both failure stories, all
load-bearing definitions/theorems, graded correspondence table
(11→8 rows), violation table, validation numbers, audit boundaries.

## Open items for aily

1. Submission timing vs main manuscript news.
2. GitHub sync done (e81f0b1 + 3be5492); Data Availability and cover letter cite 3be5492. If revisions follow Amani recheck, update again.
3. Confirm AI disclosure union wording; suggested/opposed reviewers.
4. Traditional subscription route, not OA (checklist reminder).


## Revision after Amani recheck (aff4ac3 version, 2026-12-24 evening)

Amani found no high-severity issue. Medium/low fixes applied locally;
**not pushed, not submitted**:

1. **Data Availability pin disambiguated.** Commit `3be5492` now stated
   to pin the checked Lean code only (lean-kernel/, lean-protocol/ incl.
   violations runner); it does not contain the final manuscript source.
   Manuscript/figures point to `paper-lean-pipeline/` at repository
   HEAD, accompanying submission files authoritative. Same wording in
   cover letter and checklist.
2. **Section 5 expanded** into Table 7, empirical-link coverage vs.
   explicit non-coverage (exact enumeration, C matrix, screener
   78/101,659, violations runner, certificate scripts, CI; uncovered:
   production C/RNG/float/mixing, semantic bypass, external
   certificates, end-to-end composition). Repetition in Discussion /
   Conclusion / appendix trimmed to hold 32 pages.
3. **Fig. 1**: "proved distribution" -> "proved kernel matrix"; boxes
   reordered Protocol / Screener / Sampler / Execution to match title
   and body; footer counts (20 + 36 + 122). Regenerated and visually
   checked.
4. **Declarations overlap disambiguated**: no duplication with the two
   companion manuscripts vs. disclosed merger of the two unsubmitted
   predecessor drafts. Screening companion cited by full title
   ("Screening Dynamics for a Manifold Phase in Causal Sets: A Negative
   Result in the Naturally Labelled Ensemble") in intro, declarations,
   cover letter, checklist, and new reference [7]; companion reference
   [6] gained the repository URL.
5. **Title order** changed to "Protocol, Screener, and Sampler" in both
   tex versions, cover letter, checklist, Fig. 1 caption.
6. **Affiliation city / ORCID**: author line unchanged; checklist now
   instructs adding city and ORCID in the submission system.
7. **Sixth violation accuracy** (Amani increment): the runner test
   exercises `casesOn` specifically; `.rec`/`.noConfusion` absence is
   inferred from the private-implementation design, not separately
   regression-tested. Stated in Section 3 text, violations table row 6,
   Section 6, and appendix. Not expanded to eight files.

Recompiled three passes each: main **32 pages**, main-article
**26 pages**, 0 overfull / 0 undefined / 0 LaTeX warnings. Visual checks:
Fig. 1 page, Table 7 page, declarations page. Zip rebuilt and
independently unzipped/recompiled (see hash in final report; this file
is not inside the zip).
