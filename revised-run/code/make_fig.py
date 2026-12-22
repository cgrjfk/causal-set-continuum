import csv, os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
base=os.path.expanduser('~/workspace/causal-set-benchmark/revised-run')
rows=list(csv.DictReader(open(f'{base}/data/scan_summary.csv')))
fig,axes=plt.subplots(1,3,figsize=(13,5.2))
for ax,col,lab in zip(axes,['SN','f','h'],[r'$\langle S\rangle/N$',r'$f_{\rm ord}$',r'height $h$']):
    for N in [64,128]:
        for init,mk in [('empty','o'),('chain','s')]:
            r=[x for x in rows if int(x['N'])==N and x['init']==init]
            ax.plot([float(x['beta']) for x in r],[float(x[col]) for x in r],marker=mk,label=f'N={N} {init}')
    ax.set_xlabel(r'$\beta$'); ax.set_ylabel(lab); ax.grid(alpha=.3)
axes[0].legend(fontsize=11)
for ax in axes: ax.tick_params(labelsize=12); ax.xaxis.label.set_size(14); ax.yaxis.label.set_size(14)
fig.suptitle('Experiment C rerun: corrected addable kernel (second-half chain means)')
fig.tight_layout()
out=os.path.expanduser('~/workspace/goals/causal-set-paper-submission-preparation/files/ijmpa-revised-v2/figures/figC_beta_scan.png')
fig.savefig(out,dpi=200); print(out)
