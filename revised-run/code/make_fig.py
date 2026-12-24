#!/usr/bin/env python3
"""Experiment C rerun figure (corrected addable kernel) from scan summary.

Default output is revised-run/figures/figC_beta_scan.png so running this
never overwrites the current paper figure.  To update the paper figure
explicitly:  --out ../../paper-epjplus/figC_beta_scan.png
(relative to revised-run/code/, i.e. <repo>/paper-epjplus/figC_beta_scan.png).
"""
import argparse, csv, os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

ap = argparse.ArgumentParser(description=__doc__)
ap.add_argument('--out', default=None,
                help='output PNG (default: revised-run/figures/'
                     'figC_beta_scan.png; pass the paper-epjplus path '
                     'explicitly to overwrite the paper figure)')
ap.add_argument('--summary', default=None,
                help='scan_summary.csv (default: revised-run/data/)')
args = ap.parse_args()

base = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
summary = args.summary or f'{base}/data/scan_summary.csv'
with open(summary) as fh:
    rows = list(csv.DictReader(fh))
fig, axes = plt.subplots(1, 3, figsize=(13, 5.2))
for ax, col, lab in zip(axes, ['SN', 'f', 'h'],
                        [r'$\langle S\rangle/N$', r'$f_{\rm ord}$',
                         r'height $h$']):
    for N in [64, 128]:
        for init, mk in [('empty', 'o'), ('chain', 's')]:
            r = [x for x in rows if int(x['N']) == N and x['init'] == init]
            ax.plot([float(x['beta']) for x in r],
                    [float(x[col]) for x in r], marker=mk,
                    label=f'N={N} {init}')
    ax.set_xlabel(r'$\beta$'); ax.set_ylabel(lab); ax.grid(alpha=.3)
axes[0].legend(fontsize=11)
for ax in axes:
    ax.tick_params(labelsize=12)
    ax.xaxis.label.set_size(14); ax.yaxis.label.set_size(14)
fig.suptitle('Experiment C rerun: corrected addable kernel '
             '(second-half chain means)')
fig.tight_layout()
out = args.out or os.path.join(base, 'figures', 'figC_beta_scan.png')
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
tmp = f'{out}.tmp{os.getpid()}.png'
fig.savefig(tmp, dpi=200)
os.replace(tmp, out)
print(out)
