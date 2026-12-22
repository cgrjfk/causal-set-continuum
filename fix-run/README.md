# Kernel correction

The original MCMC kernel (`../code/mcmc.c`: add an incomparable pair with
transitive closure, remove a cover relation, count-ratio Hastings) is
**irreversible**: an add can bypass existing covers, so removing the added
pair does not restore the previous state. Detailed balance does not hold
and the stationary distribution is not exp(beta*S). All dynamical numbers
produced with the old kernel are **withdrawn**.

- `fix-report.md` — proof of irreversibility, exact-enumeration bias
  quantification, corrected kernels, and impact grading.
- `code/fix.c` — corrected kernels (addable single-relation add / cover
  removal recommended); `code/exact.py` — small-N exact enumeration, all-pairs detailed-balance
  check, row-sum/support assertions and BFS connectivity (N in {3,5,6,7},
  max residual <=4.1e-20; run: `python3 code/exact.py data/exact.json`);
  `code/check_c_vs_exact.py` — production C kernel (default addable)
  vs exact means at N=7.
- `data/exact.json`, `data/exact.log` — enumeration results;
  `data/key_summary.csv`, `data/key.log` — key-point rerun summary;
  `data/wl_*.log` — wide-window WL probe logs. (Large per-chain series
  CSVs are not in this repository; the summary tables above are.)
