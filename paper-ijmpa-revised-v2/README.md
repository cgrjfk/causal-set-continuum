# IJMPA manuscript — revised v2 (corrected kernel)

Revised manuscript after the MCMC kernel correction (2026-12-22).
`main-ijmpa.tex` (27 pages, World Scientific class `ws-ijmpa.cls/.bst`)
uses the corrected addable move set, replaces all dynamical numbers,
withdraws the old parallel-tempering conclusions, and discloses the
kernel error in a dedicated Kernel correction subsection.

Figures are committed in `figures/` (`figA_calibration.png`,
`figB_layered_vs_sprinkling.png`, `figC_beta_scan.png`; figC regenerable
via `../revised-run/code/make_fig.py` with repo-relative paths), so a
clone compiles directly: `pdflatex main-ijmpa.tex` (three passes). The earlier submission version is preserved in `../paper-ijmpa/`.
