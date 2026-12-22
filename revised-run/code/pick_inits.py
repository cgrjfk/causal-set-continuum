import os
import csv, glob, os
base=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data')
pool=[] # (S, beta, proposal)
for fn in glob.glob(base+'/pool_b*.csv'):
    beta=fn.split('_b')[-1][:-4]
    for r in csv.DictReader(open(fn)):
        pool.append((float(r['action']),beta,int(r['proposal'])))
pool.sort(); print('pool S range',pool[0],pool[-1],len(pool))
windows=[(lo,lo+256) for lo in range(-1152,2304,128)]
jobs=[]
for lo,hi in windows:
    cand=[p for p in pool if lo+32<=p[0]<hi-32]
    if not cand:
        print('NO INIT',lo,hi); continue
    S,beta,prop=min(cand,key=lambda p:abs(p[0]-(lo+hi)/2))
    lines=open(f'{base}/pool_b{beta}.txt').read().splitlines()
    idx=[i for i,l in enumerate(lines) if l==f'SNAP {prop}'][0]
    name=f"w{lo}_{hi}".replace('-','m')
    init=f'data/init_{name}.txt'
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..',init),'w').write('\n'.join(lines[idx+1:idx+65])+'\n')
    jobs.append(f"{name} {lo} {hi} {init}")
    print(name,'init S',S,'beta',beta)
open(base+'/wlfull_jobs.txt','w').write('\n'.join(jobs)+'\n')
