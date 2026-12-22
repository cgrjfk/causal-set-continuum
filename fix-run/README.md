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
  removal recommended); `code/exact.py` — small-N exact enumeration and
  detailed-balance verification (N<=7).
