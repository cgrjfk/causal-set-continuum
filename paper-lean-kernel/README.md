# Machine-Checked Detailed Balance for a Causal-Set MCMC Kernel

Draft manuscript: *Machine-Checked Detailed Balance for a Causal-Set
Markov Chain Monte Carlo Kernel: Lean 4 Formalisation of the Complete
Addable/Remove-Cover Transition Matrix* (19 pages, Springer `sn-jnl`
template, `sn-mathphys-num` bibliography style).

- `main-lean.tex` — manuscript source. Compile with `pdflatex`
  (three passes) in this directory.
- `sn-jnl.cls`, `sn-mathphys-num.bst` — Springer template files.
- `fig1_kernel_verification.png` — kernel verification schematic.
- `figC_beta_scan.png` — beta-scan figure (reused from the companion
  manuscript, attributed in the caption).

The core result is the Lean 4 formalisation in
[`../lean-kernel/`](../lean-kernel/) (982 lines, 50 theorems, no
`sorry`): structural reversibility of the addable/remove-cover moves,
connectivity of the move graph, the complete transition matrix
(including rejection self-loop and empty-branch boundaries),
row-stochasticity, full-matrix detailed balance for an arbitrary
action, and stationarity of the target distribution. Exact
enumeration at small N and condensed beta-scan / Wang–Landau results
are included as numerical validation, together with a disclosure of
an earlier irreversible-kernel error and the withdrawal of results
obtained with it.

Known gaps stated in the manuscript: the production C code is not
itself verified; the formalisation counts ordered pairs while the
production code uses the naturally labelled i<j convention;
aperiodicity and mixing rates are not formalised.
- Related work section covers formal Metropolis--Hastings correctness,
  proof-assistant sampler/Markov-chain verification, and poset /
  causal-set sampling literature.
