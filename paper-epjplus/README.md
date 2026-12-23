# EPJ Plus manuscript version

`main-epjplus.tex` is the EPJ Plus (Springer Nature `sn-jnl`, `sn-mathphys-num`)
formatting of the corrected manuscript: same science and numbers as
`../paper-ijmpa-revised-v2/`, with the kernel-correction disclosure retained
and Statements and Declarations added (funding, competing interests, author
contributions, data/code availability, AI use).

Contents:

- `main-epjplus.tex` — manuscript source (bibliography embedded).
- `sn-jnl.cls`, `sn-mathphys-num.bst` — Springer Nature template files
  (bst comment smart quotes normalized to straight quotes for UTF-8).
- `figA_calibration.png`, `figB_layered_vs_sprinkling.png`,
  `figC_beta_scan.png` — figures, identical to
  `../paper-ijmpa-revised-v2/figures/`.

Build:

```sh
pdflatex main-epjplus.tex
pdflatex main-epjplus.tex
pdflatex main-epjplus.tex
```

28 pages. The corrected addable kernel, exact-enumeration verification, and
re-measurement data are in `../fix-run/` and `../revised-run/`. All
old-kernel dynamical numbers are withdrawn; see the root README.
