# Revised dynamical run (corrected addable kernel)

Re-measurement with the corrected kernel: beta scan (N=64/128, empty/chain
dual initialization) and windowed Wang-Landau (N=64).

- `data/scan_summary.csv` — scan summary; `data/wl_stitched_logg.csv` —
  stitched log g(S).
- `code/wl.c`, `code/analyze_scan.py`, `code/stitch_wl.py`.

Headline: beta=0 ordering fraction f~0.32-0.39 (old kernel gave ~0.99);
transition region beta~0.09-0.2 with dual-initialization splitting;
WL equal-weight beta_c~0.166, barrier <~0.9 (indicative, single window set).
