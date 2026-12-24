# Submission Checklist — Merged Lean Pipeline Manuscript (EPJ Plus)

Prepared 2026-12-24; updated after repository audit 2026-12-24. Nothing submitted. Merged package synced to GitHub paper-lean-pipeline/ (baseline HEAD 963b216 before the audit-fix sync). Checked Lean code is pinned at 0a51350, the first commit containing the violations runner whose Lean CI run (#10) passed both jobs; the earlier pin 3be5492 had a red CI run (#9) from a comment-grep false positive and is no longer cited. The merged
manuscript replaces the separate sampler (paper 2) and protocol-as-code
(paper 4) submission plans; neither predecessor was submitted.

Manuscript: **Machine-Checked Components of a Target-Blind Causal-Set
Research Pipeline: Protocol, Screener, and Sampler in Lean 4**
Author: Guorui Chen, Independent Researcher, China
ORCID: 0009-0009-8221-1963 · Email: hjk256379@gmail.com
Submission version: `main.tex` / `main.pdf`, 32 pages, abstract 223
whitespace tokens. Article version: `main-article.tex` / `main-article.pdf`,
26 pages (reading copy; submit the sn-jnl version).

## A. Decisions for aily before submitting

- [ ] **Submission timing**: wait for news on the main manuscript
      EPJP-D-26-09505 (desk decision / reviews) or submit now? If the main
      manuscript's status changes, update the overlap disclosure and the
      `companion` reference wording. Verify its status on submission day.
- [ ] **Data Availability pin (revised after Amani recheck)**: commit
      `0a51350f387f84f72a643289502736f570a64982` pins the checked Lean code
      (lean-kernel/, lean-protocol/ incl. violations runner) only; it does
      NOT contain the final manuscript source. Declarations and cover
      letter now state this explicitly and point to `paper-lean-pipeline/`
      at repository HEAD, with accompanying submission files authoritative.
      After syncing the final tex/figures, re-verify HEAD contains them.
- [ ] **AI disclosure wording**: confirm the union wording (ChatGPT
      assisted companion-study drafting; Muse (Meta AI) assisted
      formalisation/code/numerics/figures/drafting/merging) matches actual
      use.
- [ ] **Suggested/opposed reviewers**: fill in or leave blank.

## B. Editorial Manager fields

- [ ] Title as above; running title: "Machine-Checked Components of a
      Causal-Set Pipeline" (verify length limit in the system).
- [ ] Author Guorui Chen; affiliation Independent Researcher, China;
      corresponding author; email hjk256379@gmail.com; ORCID
      0009-0009-8221-1963 linked to the submission account.
      **In the submission system, add the affiliation city and the ORCID
      to the author record** (manuscript author line carries neither;
      do not edit the tex author line for this).
- [ ] Abstract, keywords, PACS (04.60.-m, 02.70.Uu, 68Q60) copied from
      `main.tex` exactly.
- [ ] Article type: Regular Article (verify system options).
- [ ] **Publication route: traditional subscription, NOT Open Access.**
      If the system presents OA/APC options, choose non-OA; if a fee
      confirmation appears, stop and re-check before continuing.
- [ ] Funding: no funding. Competing interests: none.
- [ ] Data availability and AI-use statements identical to the
      manuscript Declarations (code pin 0a51350; manuscript at HEAD /
      submission files authoritative).
- [ ] Related manuscripts: main manuscript EPJP-D-26-09505 under review;
      screening companion "Screening Dynamics for a Manifold Phase in
      Causal Sets: A Negative Result in the Naturally Labelled Ensemble"
      only as "submission package prepared, not yet submitted" —
      no manuscript number.
- [ ] Cover letter: paste/upload `cover-letter.md` (code pin + HEAD wording).

## C. Files

- [ ] `main.tex` (sn-jnl, sn-mathphys-num), `main.pdf`
- [ ] `fig-pipeline.pdf`, `fig-dataflow.pdf`, `fig-bias.pdf`
      (the three figures actually included in the text)
- [ ] `sn-jnl.cls`, `sn-mathphys-num.bst` if the system requires them
- [ ] `cover-letter.md`, this checklist (not uploaded)
- [ ] Submission zip `lean-pipeline-submission.zip`: source, PDF,
      included figures, template files, cover letter, checklist;
      independently unzipped and recompiled (see `audit-report.md`)
- [ ] System-generated proof checked page by page before final submit:
      title page, architecture figure/table, algorithm, sampler theorems,
      audit/conclusion, declarations, appendix, references; zero
      undefined citations/references.

## D. Final consistency checks

- [ ] Numbers: 0.423 vs 0.752; 2.3×10⁻¹⁶ matrix agreement; 78/78;
      101,659 exhaustive; six violations; theorem counts 122 and
      36+20=56 only in appendix/figure, not in title/abstract.
- [ ] Honest boundaries present: no end-to-end composition claim;
      delta+cases extraction; semantic bypasses; exact-oracle vacuity;
      conditional approximate bound; production C/RNG/floating point/
      mixing unproved; witness-strength irreducibility/aperiodicity;
      external screener certificates; N≤7 d_int-undefined caveat.
- [ ] Overlap: merged manuscript replaces separate paper 2/4 plans;
      neither submitted; no duplicate publication.
- [ ] Main manuscript EPJP-D-26-09505 status wording current;
      screening manuscript not claimed submitted.
- [ ] Declarations complete: funding, competing interests, contributions,
      companion relationship, data/code availability, AI use, author
      identification with ORCID and email.
