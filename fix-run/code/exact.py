#!/usr/bin/env python3
"""Exact enumeration of naturally labeled posets + sparse transition checks.
State = tuple of future bitmasks F[i]. Transitive iff j in F[i] => F[j] subset F[i].
"""
import json, math, os, sys

MODES = ("orig", "reject", "addable")
DIMS = (2, 4)

def require(cond, msg):
    """Explicit check (not assert: must survive python -O)."""
    if not cond:
        raise AssertionError(msg)
from collections import deque
from collections import defaultdict
import numpy as np

def enumerate_posets(N):
    states=[]; F=[0]*N
    def rec(i):
        if i<0: states.append(tuple(F)); return
        cand=list(range(i+1,N))
        for mask in range(1<<len(cand)):
            s=0
            for k,j in enumerate(cand):
                if mask>>k & 1: s|=1<<j
            if all(not (s>>j & 1) or not (F[j] & ~s) for j in cand):
                F[i]=s; rec(i-1)
        F[i]=0
    rec(N-1); return states

def stats(F,N,dim=2):
    require(dim in DIMS, f'dim must be one of {DIMS}, got {dim!r}')
    rel=sum(bin(x).count('1') for x in F); past=[0]*N
    for i in range(N):
        m=F[i]
        while m:
            lsb=m&-m; j=lsb.bit_length()-1; past[j]|=1<<i; m^=lsb
    Nk=[0,0,0,0]; links=[]; incomp=[]; addable=[]
    for i in range(N):
        for j in range(i+1,N):
            if F[i]>>j & 1:
                cnt=bin(F[i]&past[j]).count('1')
                if cnt<4: Nk[cnt]+=1
                if cnt==0: links.append((i,j))
            else:
                incomp.append((i,j))
                if past[i] & ~past[j]==0 and F[j] & ~F[i]==0: addable.append((i,j))
    S=(N-2*Nk[0]+4*Nk[1]-2*Nk[2]) if dim==2 else \
      (N-Nk[0]+9*Nk[1]-16*Nk[2]+8*Nk[3])
    return dict(rel=rel,f=2*rel/(N*(N-1)),S=S,Nk=Nk,dim=dim,
                links=links,incomp=incomp,addable=addable)

def add_closure(F,N,i,j):
    A=[a for a in range(N) if a==i or (F[a]>>i & 1)]
    B=[b for b in range(N) if b==j or (F[j]>>b & 1)]
    G=list(F); added=0
    for a in A:
        for b in B:
            if not (G[a]>>b & 1): added+=1
            G[a]|=1<<b
    return tuple(G),added

def build(states,st,N,mode,beta):
    require(mode in MODES, f'mode must be one of {MODES}, got {mode!r}')
    idx={s:k for k,s in enumerate(states)}
    trans=[defaultdict(float) for _ in states]
    irrev=tot=0
    for k,s in enumerate(states):
        props=st[k]['addable'] if mode=='addable' else st[k]['incomp']
        if not props: trans[k][k]+=0.5
        else:
            for (i,j) in props:
                tot+=1
                if mode=='addable':
                    G=list(s); G[i]|=1<<j; G=tuple(G); added=1
                else:
                    G,added=add_closure(s,N,i,j)
                if added>1: irrev+=1
                if mode=='reject' and added>1:
                    trans[k][k]+=0.5/len(props); continue
                g=idx[G]
                logq=math.log(len(props))-math.log(len(st[g]['links']))
                acc=min(1.0,math.exp(beta*(st[g]['S']-st[k]['S'])+logq))
                trans[k][g]+=0.5/len(props)*acc
                trans[k][k]+=0.5/len(props)*(1-acc)
        props=st[k]['links']
        if not props: trans[k][k]+=0.5
        else:
            for (i,j) in props:
                G=list(s); G[i]&=~(1<<j); G=tuple(G); g=idx[G]
                rev=len(st[g]['addable']) if mode=='addable' else len(st[g]['incomp'])
                logq=math.log(len(props))-math.log(rev)
                acc=min(1.0,math.exp(beta*(st[g]['S']-st[k]['S'])+logq))
                trans[k][g]+=0.5/len(props)*acc
                trans[k][k]+=0.5/len(props)*(1-acc)
    return trans,irrev,tot

def stationary(trans):
    n=len(trans); v=np.ones(n)/n
    # convert to arrays
    src=[];dst=[];val=[]
    for k,d in enumerate(trans):
        for g,p in d.items(): src.append(k);dst.append(g);val.append(p)
    src=np.array(src);dst=np.array(dst);val=np.array(val)
    for it in range(100000):
        w=np.bincount(dst,weights=v[src]*val,minlength=n)
        if np.max(np.abs(w-v))<1e-13:
            require(abs(w.sum()-1)<1e-10, f"stationary mass {w.sum()}")
            return w,it
        v=w
    raise AssertionError(f"stationary() did not converge in 100000 iterations (max change {np.max(np.abs(w-v)):.3e})")

def bfs_components(trans):
    n=len(trans); seen={0}; dq=deque([0])
    # undirected support graph, self-loops ignored
    adj=[set() for _ in range(n)]
    for k,d in enumerate(trans):
        for g,p in d.items():
            if p>0 and g!=k: adj[k].add(g); adj[g].add(k)
    while dq:
        k=dq.popleft()
        for g in adj[k]:
            if g not in seen: seen.add(g); dq.append(g)
    return len(seen)

def main():
    if len(sys.argv)!=2:
        sys.exit('usage: exact.py <output.json>')
    out={}
    for N in [3,5,6,7]:
        states=enumerate_posets(N); st=[stats(s,N) for s in states]
        S=np.array([x['S'] for x in st],float); f=np.array([x['f'] for x in st])
        print(f"N={N} states={len(states)} exact b0 <S>={S.mean():.6f} <f>={f.mean():.6f}",flush=True)
        out[f'N{N}']={'states':len(states)}
        for beta in [0.0,0.3]:
            w=np.exp(beta*(S-S.max())); w/=w.sum()
            out[f'N{N}'][f'exact_b{beta}']={'S':float(w@S),'f':float(w@f)}
            print(f"  exact beta={beta} <S>={w@S:.6f} <f>={w@f:.6f}",flush=True)
            for mode in ['orig','reject','addable']:
                trans,irrev,tot=build(states,st,N,mode,beta)
                # row-sum and support-symmetry assertions (all directed pairs)
                for k,d in enumerate(trans):
                    require(abs(sum(d.values())-1)<1e-10,
                            f"row {k} sums to {sum(d.values())}")
                support_asym=sum(1 for k,d in enumerate(trans) for g,p in d.items()
                                 if p>0 and g!=k and trans[g].get(k,0.0)==0.0)
                if mode in ('reject','addable'):
                    require(support_asym==0,
                            f"{mode} support asymmetric on {support_asym} directed edges")
                # DB residual over ALL directed pairs: max |pi_i P_ij - pi_j P_ji|
                db=0.0
                for k,d in enumerate(trans):
                    for g,p in d.items():
                        db=max(db,abs(w[k]*p-w[g]*trans[g].get(k,0.0)))
                reached=bfs_components(trans)
                if mode in ('reject','addable'):
                    require(reached==len(states),
                            f"{mode} BFS reached {reached}/{len(states)}")
                v,it=stationary(trans)
                print(f"    {mode:8s} b={beta} stat<S>={v@S:.6f} <f>={v@f:.6f} dS={v@S-w@S:+.6f} df={v@f-w@f:+.6f} "
                      f"maxDB={db:.3e} L1={np.abs(v-w).sum():.2e} irrev_frac={irrev/tot:.4f} iters={it} bfs_reached={reached}/{len(states)} support_asym={support_asym}",flush=True)
                out[f'N{N}'][f'{mode}_b{beta}']={'stat_S':float(v@S),'stat_f':float(v@f),
                    'dS':float(v@S-w@S),'df':float(v@f-w@f),'maxDB':float(db),
                    'L1':float(np.abs(v-w).sum()),'irrev_frac':irrev/tot,'bfs_reached':reached,'support_asym':support_asym}
    if len(sys.argv)!=2:
        sys.exit('usage: exact.py <output.json>')
    tmp=f'{sys.argv[1]}.tmp{os.getpid()}'
    try:
        with open(tmp,'w') as fh: json.dump(out,fh,indent=1)
        os.replace(tmp,sys.argv[1])
    except BaseException:
        if os.path.exists(tmp): os.unlink(tmp)
        raise

if __name__=='__main__': main()
