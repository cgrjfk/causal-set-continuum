import os
import csv, glob, re, statistics, math, json, os
def ess(x):
    n=len(x); m=sum(x)/n; v=sum((a-m)**2 for a in x)/n
    if v==0: return float(n)
    tau=0.5
    for lag in range(1,min(n,2000)):
        c=sum((x[i]-m)*(x[i+lag]-m) for i in range(n-lag))/(n-lag)/v
        if lag>5 and c<0: break
        tau+=c
    return n/(2*max(tau,0.5))
rows=[]
for fn in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data','scan_N*_b*_*.csv'))):
    m=re.search(r'scan_N(\d+)_b([\d.]+)_(\w+)\.csv',fn); N,beta,init=int(m.group(1)),float(m.group(2)),m.group(3)
    data=list(csv.DictReader(open(fn)))
    half=data[len(data)//2:]
    def col(c,rr=half): return [float(r[c]) for r in rr]
    q=len(data)//4
    acc=(int(data[-1]['accepted_cum'])-int(data[len(data)//2]['accepted_cum']))/(int(data[-1]['proposal'])-int(data[len(data)//2]['proposal']))
    rows.append(dict(N=N,beta=beta,init=init,props=int(data[-1]['proposal']),
      SN=statistics.mean(col('action_density')), SN_sd=statistics.pstdev(col('action_density')),
      f=statistics.mean(col('ordering_fraction')), h=statistics.mean(col('height')), acc=acc,
      ess_S=ess(col('action_density')), ess_f=ess(col('ordering_fraction')),
      SN_q3=statistics.mean([float(r['action_density']) for r in data[2*q:3*q]]),
      SN_q4=statistics.mean([float(r['action_density']) for r in data[3*q:]]),
      f_q3=statistics.mean([float(r['ordering_fraction']) for r in data[2*q:3*q]]),
      f_q4=statistics.mean([float(r['ordering_fraction']) for r in data[3*q:]])))
rows.sort(key=lambda r:(r['N'],r['beta'],r['init']))
out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data','scan_summary.csv')
with open(out,'w',newline='') as fh:
    w=csv.DictWriter(fh,fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
for r in rows: print(f"N{r['N']} b{r['beta']:<5} {r['init']:<5} S/N={r['SN']:8.3f} f={r['f']:.3f} h={r['h']:6.2f} acc={r['acc']:.3f} ESS_S={r['ess_S']:.0f} driftSN={r['SN_q4']-r['SN_q3']:+.3f} driftf={r['f_q4']-r['f_q3']:+.3f}")
print('\nDual diffs:')
from itertools import groupby
for (N,beta),g in groupby(rows,key=lambda r:(r['N'],r['beta'])):
    g=list(g)
    if len(g)==2: print(f"N{N} b{beta}: dSN={abs(g[0]['SN']-g[1]['SN']):.3f} df={abs(g[0]['f']-g[1]['f']):.3f} dh={abs(g[0]['h']-g[1]['h']):.2f}")
