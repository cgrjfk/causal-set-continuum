# Proving the Sampler Correct: Machine-Checked Detailed Balance for a Causal-Set MCMC Kernel

Draft manuscript: *Proving the Sampler Correct: Machine-Checked Detailed Balance for a Causal-Set Markov Chain Monte Carlo Kernel in Lean 4* (24 pages, Springer `sn-jnl`
template, `sn-mathphys-num` bibliography style).

- `main-lean.tex` — manuscript source. Compile with `pdflatex`
  (three passes) in this directory.
- `sn-jnl.cls`, `sn-mathphys-num.bst` — Springer template files.
- `fig1_kernel_verification.png` — kernel verification schematic
  (115 theorems; C-vs-exact transition-matrix check).
- `figC_beta_scan.png` — beta-scan figure (redrawn from the companion
  manuscript's scan data, attributed in the caption).
  Both figures are set at full text width.

The core result is the Lean 4 formalisation in
[`../lean-kernel/`](../lean-kernel/) (2089 lines, 115 theorems, no
`sorry`): structural reversibility of the addable/remove-cover moves,
connectivity of the move graph, the complete transition matrix
(including rejection self-loop and empty-branch boundaries),
row-stochasticity, full-matrix detailed balance for an arbitrary
action, and stationarity of the target distribution. Exact
enumeration at small N and condensed beta-scan / Wang–Landau results
are included as numerical validation, together with a disclosure of
an earlier irreversible-kernel error and the withdrawal of results
obtained with it.

Both counting conventions are formalised: the general ordered-pair
kernel and the naturally labelled `Fin N`, `i<j` kernel matching the
production C code, each with an aperiodicity witness (cover-free
self-loop at least 1/2). An executable rational kernel (`execKernelQ`)
is proved entry-by-entry equal to the abstract labelled kernel given
acceptance oracles (`execKernelQ_cast_eq_kernelNatP`). Known gaps
stated in the manuscript: the production C code, its RNG and
floating-point `exp` are not themselves verified; convergence rates
and mixing are not formalised.
- Related work section covers formal Metropolis--Hastings correctness,
  proof-assistant sampler/Markov-chain verification, and poset /
  causal-set sampling literature.
- Layer 3 validation is an entry-by-entry C-vs-exact transition-matrix
  comparison (`../fix-run/code/check_c_matrix_vs_exact.py`;
  max |P_C - P_exact| = 2.2e-16 at N<=7, negative control 0.275).
