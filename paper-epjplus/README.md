# EPJ Plus manuscript version

`main-epjplus.tex` is the EPJ Plus (Springer Nature `sn-jnl`,
`sn-mathphys-num`) formatting of the corrected manuscript
*Target-Blind Continuum Emergence in Causal Set Quantum Gravity:
A Falsifiable Phase, Crossover, and Renormalization-Group Program*
(manuscript EPJP-D-26-09505, under review), with the
kernel-correction disclosure retained and Statements and
Declarations added (funding, competing interests, author
contributions, data/code availability, AI use).

Contents:

- `main-epjplus.tex` — manuscript source (bibliography embedded).
- `sn-jnl.cls`, `sn-mathphys-num.bst` — Springer Nature template
  files, vendored third-party material (bst comment smart quotes
  normalized to straight quotes for UTF-8; see
  `../THIRD_PARTY_NOTICES.md` for provenance and license statements).
- `figA_calibration.png`, `figB_layered_vs_sprinkling.png` —
  calibration/controls figures, byte-identical to the copies in
  `../figures/`.
- `figC_beta_scan.png` — corrected-kernel β-scan figure, plotted
  from `../revised-run/data/` by `../revised-run/code/make_fig.py`.
  ⚠️ Not the same file as `../figures/figC_beta_scan.png`, which is
  the withdrawn old-kernel figure (see `../figures/README.md`).

Build:

```sh
pdflatex main-epjplus.tex
pdflatex main-epjplus.tex
pdflatex main-epjplus.tex
```

28 pages. CI compiles this manuscript on changes under
`paper-epjplus/` (`.github/workflows/tex.yml`) and asserts the
28-page count. The corrected addable kernel, exact-enumeration
verification, and re-measurement data are in `../fix-run/` and
`../revised-run/`. All old-kernel dynamical numbers are withdrawn;
see the root README.
