import os
import csv,glob,math,os,statistics
base=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data')
files=[]
for fn in glob.glob(base+'/wlfull_*_logg.csv'):
    rows=list(csv.DictReader(open(fn))); lo=min(float(r['bin_lo']) for r in rows)
    if lo<=1664: files.append(fn)
for lo in [1792,1888,1984]: files.append(f'{base}/wlhigh_wh{lo}_{lo+192}_logg.csv')
wins=[]
for fn in files:
    rows=list(csv.DictReader(open(fn))); bins={float(r['bin_lo']):float(r['logg']) for r in rows if int(r['visited'])}
    wins.append((min(bins),bins,fn))
wins.sort(); print(len(wins),'windows')
stitched=dict(wins[0][1]); res=[]
for lo,bins,fn in wins[1:]:
    ov=[b for b in bins if b in stitched]; off=statistics.mean(stitched[b]-bins[b] for b in ov)
    r=[stitched[b]-(bins[b]+off) for b in ov]; res.append((lo,math.sqrt(statistics.mean(x*x for x in r))))
    for b,v in bins.items(): stitched[b]=(stitched[b]+v+off)/2 if b in stitched else v+off
print('residual RMS by lo:',[(int(a),round(b,3)) for a,b in res])
print('median RMS',round(statistics.median(b for a,b in res),3),'max',round(max(b for a,b in res),3))
S=sorted(stitched); centers=[s+16 for s in S]; lg=[stitched[s] for s in S]
with open(base+'/wl_stitched_logg.csv','w',newline='') as f:
    w=csv.writer(f); w.writerow(['bin_lo','center','logg'])
    for s,c,v in zip(S,centers,lg): w.writerow([s,c,v])
for beta in [0,0.06,0.09,0.12,0.15,0.16,0.17,0.18,0.2]:
    mx=max(v+beta*c for v,c in zip(lg,centers)); ws=[math.exp(v+beta*c-mx) for v,c in zip(lg,centers)]
    mean=sum(w*c for w,c in zip(ws,centers))/sum(ws)
    # weight above S=1000
    wh=sum(w for w,c in zip(ws,centers) if c>1000)/sum(ws)
    print(f'beta={beta} <S>/N={mean/64:.2f} P(S>1000)={wh:.3f}')
# F profile minima smoothed
def minima(beta):
    f=[-(v+beta*c) for v,c in zip(lg,centers)]
    fs=[statistics.mean(f[max(0,i-1):i+2]) for i in range(len(f))]
    loc=[i for i in range(1,len(fs)-1) if fs[i]<=fs[i-1] and fs[i]<=fs[i+1]]
    return fs,[(centers[i],round(fs[i]-min(fs),2)) for i in loc]
for beta in [0.12,0.14,0.15,0.16,0.17,0.18]:
    print('beta',beta,'F minima',minima(beta)[1])

# Equal-weight beta_c: saddle bin = unsmoothed F_beta maximum between the two
# minima (bins are [bin_lo,bin_lo+32), represented by center=bin_lo+16);
# weight below = sum over centers < saddle center, above = centers >= saddle.
def equal_weight(beta):
    f=[-(v+beta*c) for v,c in zip(lg,centers)]
    # two lowest local minima separated by the intervening maximum
    loc=[i for i in range(1,len(f)-1) if f[i]<=f[i-1] and f[i]<=f[i+1]]
    loc=sorted(loc,key=lambda i:f[i])[:2]; i1,i2=sorted(loc)
    isad=max(range(i1,i2+1),key=lambda i:f[i])
    mx=max(v+beta*c for v,c in zip(lg,centers))
    ws=[math.exp(v+beta*c-mx) for v,c in zip(lg,centers)]
    below=sum(w for w,c in zip(ws,centers) if c<centers[isad])/sum(ws)
    return below,centers[i1],centers[isad],centers[i2]
for beta in [0.16,0.162,0.164,0.166,0.168,0.17]:
    print('equal-weight beta',beta,'below/saddle/above-min:',equal_weight(beta))
