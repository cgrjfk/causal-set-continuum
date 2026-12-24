# Third-party notices

This file records provenance facts for third-party material vendored in
this repository. It is a factual record, not a legal opinion.

## Springer Nature LaTeX template (`sn-jnl`, `sn-mathphys-num`)

Vendored copies (byte-identical pairs, SHA-256 checked 2026-12-24):

| File | Locations | SHA-256 |
|---|---|---|
| `sn-jnl.cls` | `paper-epjplus/`, `paper-lean-pipeline/` | `36d0c3273a59d48dc6a9c7b080dfa1ec50dc10229d8751568d1f2e490ffa5ecc` |
| `sn-mathphys-num.bst` | `paper-epjplus/`, `paper-lean-pipeline/` | `e0ec2f325ab01bf6e20592b602ffb58a5cb4288c1f70524715a369e33336ba60` |

- Source: the Springer Nature journal article template
  (`sn-jnl` class, `sn-mathphys-num` bibliography style), as
  distributed by Springer Nature for author submissions.
  `paper-epjplus/main-epjplus.tex` records it as "Springer Nature
  LaTeX template v3.1 (December 2024), sn-mathphys-num";
  `sn-mathphys-num.bst` self-identifies as
  `2024/07/19 v1.1 bibliography style`, and `sn-jnl.cls` carries
  `\ProvidesClass{sn-jnl}[2019/11/18 v0.1: ...]`.
- License statements inside the files themselves:
  - `sn-jnl.cls` header: generated with docstrip from `classes.dtx`;
    "It may be distributed and/or modified under the conditions of
    the LaTeX Project Public License, either version 1.3c of this
    license or (at your option) any later version", with LPPL
    maintenance status "maintained". The vendored copy uses CR-only
    line endings and is marked `binary` in `.gitattributes` so git
    does not rewrite it.
  - `sn-mathphys-num.bst` header: "You are free to use this style
    file as you see fit, provided that you do not make changes to
    the file. It may be distributed under the terms of the LaTeX
    Project Public License, as described in lppl.txt in the base
    LaTeX distribution. Either version 1.0 or, at your option, any
    later version."
- Local modification (recorded in `paper-epjplus/README.md`): in the
  vendored `sn-mathphys-num.bst`, smart quotes in comments were
  normalized to straight quotes for UTF-8. No functional change is
  intended; the current file is pure ASCII. This modification is
  disclosed here because the file header quoted above says not to
  make changes to the file; whether the comment-only normalization
  is acceptable under the LPPL is not assessed here.
- `paper-screening/` does not vendor these files (it uses the
  standard `article` class).

## Scope of the repository MIT license

`LICENSE` is the MIT License, copyright (c) 2026 Guorui Chen. As a
matter of record:

- It is the license offered for the author's own material in this
  repository: the manuscripts' text, the Lean formalisations, the
  Python/C code, and the data/figures produced by that code.
- The vendored Springer Nature template files listed above are
  third-party material and carry their own license statements
  (quoted above); they are not relicensed by the MIT `LICENSE`.
- Software dependencies used but not vendored (Lean/Mathlib, NumPy,
  SciPy, pandas, matplotlib, mpmath, TeX Live packages) remain under
  their own licenses and are not covered by this repository's
  `LICENSE`.
