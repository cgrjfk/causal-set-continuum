# GitHub Sync Manifest — Merged Lean Pipeline Manuscript

> **Historical record (2026-12-24), superseded.** The sync described
> below was executed and then superseded by later syncs (Amani-fix sync,
> framing-sentence sync, repository cleanup removing the predecessor
> directories, and the audit-fix sync). Current baseline before the
> audit-fix sync: repository HEAD `963b216`; checked Lean code pinned at
> `0a51350`; article 26 pages / submission 32 pages. Do not follow the
> "do not delete" or placeholder instructions below; they describe the
> state at preparation time.

Prepared 2026-12-24. **Executed:** text files pushed at e81f0b1; PDFs/figures uploaded at 3be5492; Data Availability updated to 3be5492. Target repository: `cgrjfk/causal-set-continuum`.
Suggested new directory: `paper-lean-pipeline/`.

## Files to sync (local → repository path)

Text files (connector push suitable):

| Local file | Repository path |
|---|---|
| `main.tex` | `paper-lean-pipeline/main.tex` |
| `main-article.tex` | `paper-lean-pipeline/main-article.tex` |
| `cover-letter.md` | `paper-lean-pipeline/cover-letter.md` |
| `submission-checklist.md` | `paper-lean-pipeline/submission-checklist.md` |
| `audit-report.md` | `paper-lean-pipeline/audit-report.md` |
| `github-sync-manifest.md` | `paper-lean-pipeline/github-sync-manifest.md` |
| `make_figures.py` | `paper-lean-pipeline/make_figures.py` |
| `sn-jnl.cls` | `paper-lean-pipeline/sn-jnl.cls` |
| `sn-mathphys-num.bst` | `paper-lean-pipeline/sn-mathphys-num.bst` |

Binary files (browser upload; connector snapshot push cannot handle
binaries):

| Local file | Repository path | Note |
|---|---|---|
| `main.pdf` | `paper-lean-pipeline/main.pdf` | 32 pp submission version |
| `main-article.pdf` | `paper-lean-pipeline/main-article.pdf` | 27 pp reading copy |
| `fig-pipeline.pdf` | `paper-lean-pipeline/fig-pipeline.pdf` | regenerated merged figure |
| `fig-dataflow.pdf` | `paper-lean-pipeline/fig-dataflow.pdf` | from protocol paper |
| `fig-bias.pdf` | `paper-lean-pipeline/fig-bias.pdf` | from sampler paper |
| `lean-pipeline-submission.zip` | optional | only if a release asset is wanted; not needed in tree |

Do not sync `work/` (fragments, audit notes, page renders, compile logs)
unless aily wants the merge audit trail public; the fragments duplicate
predecessor text and could confuse overlap assessment.

## Predecessor directories

Leave `paper-lean-kernel/` and `paper-protocol/` in place as the
unsubmitted predecessor drafts (they are part of the disclosed history).
Optionally add a one-line README note in each pointing to
`paper-lean-pipeline/` as the merged successor; do not delete them
without aily's decision.

## Data Availability commit update (required before submission)

Current manuscript text says the cited commit must be updated before
submission. The sampler predecessor cited
`c1dcf4c39c41ac8ac709d23bf91123d09f8086b5`, which does not contain all
figures/scripts/manuscript revisions. After syncing:

1. Record the new commit hash (or create a release tag, e.g.
   `lean-pipeline-v1`).
2. Insert it into `main.tex` Declarations (Data and code availability)
   and `cover-letter.md` (currently a bracketed placeholder).
3. Verify by fresh clone/checkout that the commit contains
   `paper-lean-pipeline/` complete, plus `lean-kernel/` and
   `lean-protocol/` formalisations, agreement suites, certificate
   script, and matrix-check script named in the appendix.
4. Recompile `main.pdf` (and article version), rebuild
   `lean-pipeline-submission.zip`, and update `audit-report.md` hash.
5. Confirm CI green on the synced commit (sampler + protocol builds,
   sorry/axiom greps, exhaustive check).

## Suggested commit message

`paper-lean-pipeline: merged protocol+sampler+screener manuscript (32pp sn-jnl + article), figures, cover letter, checklist, audit report; replaces separate paper 2/4 submission plans (both unsubmitted)`
