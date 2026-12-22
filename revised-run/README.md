# Revised dynamical run (corrected addable kernel)

Re-measurement with the corrected kernel: beta scan (N=64/128, empty/chain
dual initialization) and windowed Wang-Landau (N=64, 26 windows stitched).

## Reproduce

Build (gcc): `gcc -O2 -o code/wl code/wl.c -lm` and
`gcc -O2 -o ../fix-run/code/fix ../fix-run/code/fix.c -lm`.
The C default mode is `addable` (corrected); scripts pass `--mode addable`
explicitly. `--mode orig` is the withdrawn irreversible kernel, kept only
for reproduction of withdrawn results.

Beta scan (per chain; full grid and seeds in `code/run_scan.sh`, seed base
2026122200 incremented per job; N=64: 3M proposals, N=128: 1.5M):

```sh
../fix-run/code/fix --n 64 --beta 0 --mode addable --seed 2026122201 \
  --proposals 3000000 --record-every 2000 --init empty \
  --out data/scan_N64_b0_empty.csv 2>data/scan_N64_b0_empty.log
bash code/run_scan.sh        # whole grid
python3 code/analyze_scan.py # -> data/scan_summary.csv
```

Wang-Landau (beta=0 in the WL acceptance; 23+3=26 windows: 23 width-256/step-128
windows covering S in [-1152,1920] plus 3 width-192 windows covering
[1792,2176]; 8M proposals/window, bin width 32, ln f 0.01 -> <1e-5,
flatness min H >= 0.8 mean H over all bins in the contiguous visited range,
checked every 10,000 proposals; per-window seeds
9200+(S_lo+1152)/128 = 9200-9222 main, 9300+(S_lo+1152)/128 = 9323-9325 high,
division exact; newly visited bins initialize log g to the mean over bins
visited so far in that window; windows above S=2176 were run but excluded
from stitching):

```sh
./code/wl --n 64 --beta 0 --mode addable --seed 9200 --proposals 8000000 \
  --record-every 200000 --init empty --init-file data/init_wm1152_m896.txt \
  --wl --wl-lo -1152 --wl-hi -896 --wl-width 32 --lnf0 0.01 \
  --lnf-target 0.00001 --logg-out data/wlfull_wm1152_m896_logg.csv \
  --out data/wlfull_wm1152_m896.csv 2>data/wlfull_wm1152_m896.log
bash code/run_wlfull.sh; bash code/run_wlhigh.sh
python3 code/stitch_wl.py    # -> data/wl_stitched_logg.csv
```

Stitching (`code/stitch_wl.py`) is sequential mean-offset anchoring with
50/50 averaging of overlap bins (not least squares); overlap residual RMS
median 0.23, max 0.72 in log g. Free-energy minima in the manuscript are
quoted both raw and after 3-bin (Delta S=96) moving-average smoothing of
F_beta(S): at the equal-weight point, smoothed minima S~720/976, saddle
~848, barriers 0.76/0.63; unsmoothed minima S~752/944, saddle ~880,
barriers 1.10/0.85.

## Data

- `data/scan_N{64,128}_b*_*.csv/.log` — per-chain series and logs;
  `data/scan_summary.csv` — summary table.
- `data/wlfull_*`, `data/wlhigh_wh{1792,1888,1984}_*` — per-window WL
  series, logs, and log g tables for the 26 stitched windows;
  `data/wl_stitched_logg.csv` — stitched log g(S), truncated at S<2176.
- `data/init_*.txt`, `data/wlfull_jobs.txt`, `data/wlhigh_jobs.txt` —
  window initial snapshots and job lists.

Headline: beta=0 ordering fraction f~0.32-0.39 at N=64 (old kernel gave
~0.99); transition region beta~0.09-0.2 with dual-initialization splitting,
equilibration not demonstrated; WL equal-weight beta_c~0.166+-0.004,
barrier Delta F~0.6-1.1 depending on smoothing (indicative only: single
window set, no independent-seed repeat, no finite-size scaling, truncated
high-S tail). N=256 was not rerun; the candidate rule was not formally
evaluated and no candidate is retained by default.
