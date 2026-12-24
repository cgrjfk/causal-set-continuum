import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
import numpy as np, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
plt.rcParams.update({"font.size":10.5,"font.family":"DejaVu Sans"})

# Fig A: verification chain (Fig. 3 in the manuscript)
# NB: 122 is the theorem total for the whole Lean file, not kernelNatP alone.
# No arrow execKernelQ -> C: there is no formal bridge (see caption).
fig, ax = plt.subplots(figsize=(7.6,3.6)); ax.set_xlim(0,10); ax.set_ylim(0,4.6); ax.axis("off")
boxes=[
 ("Mathematics","addable / cover\nHastings ratio","definition"),
 ("Lean: kernelNatP","DB + stationarity\n(file total:\n122 theorems)","proved"),
 ("execKernelQ","rational kernel\noracle acceptance","proved mod oracle"),
 ("C: fix.c","production\nsampler\nfloat exp + RNG","not proved"),
 ("Matrix check","max|dP| \u2264 2.3e-16\nN=3..7\n\u03b2 \u2208 {0,0.3,0.8}","empirical"),
]
cols=["#dbeafe","#bbf7d0","#fef9c3","#fee2e2","#e0e7ff"]
for i,(t,b,s) in enumerate(boxes):
    x=0.12+i*1.97
    ax.add_patch(FancyBboxPatch((x,1.5),1.72,2.2,boxstyle="round,pad=0.06",fc=cols[i],ec="#334155",lw=1.1))
    ax.text(x+0.86,3.38,t,ha="center",va="center",fontsize=8.8,fontweight="bold")
    ax.text(x+0.86,2.58,b,ha="center",va="center",fontsize=8.4)
    ax.text(x+0.86,1.78,s,ha="center",va="center",fontsize=8.2,style="italic",color="#475569")
# Solid derivation/refinement arrows only where a proof connects the boxes.
for i in (0,1):
    x=0.12+i*1.97
    ax.annotate("",xy=(x+1.95,2.6),xytext=(x+1.74,2.6),
                arrowprops=dict(arrowstyle="->",lw=1.6,color="#334155"))
# execKernelQ -> C: explicitly no bridge (dashed red, crossed, no arrowhead).
x=0.12+2*1.97
ax.plot([x+1.74,x+1.95],[2.6,2.6],color="#dc2626",lw=1.6,ls=(0,(2,1.5)))
ax.text(x+1.885,2.82,"x",ha="center",va="center",fontsize=10,fontweight="bold",color="#dc2626")
ax.text(x+1.885,3.90,"no bridge",ha="center",va="center",fontsize=8.5,fontweight="bold",color="#dc2626")
# C -> matrix check: empirical comparison, not derivation (dashed arrow).
x=0.12+3*1.97
ax.annotate("",xy=(x+1.95,2.6),xytext=(x+1.74,2.6),
            arrowprops=dict(arrowstyle="->",lw=1.4,color="#475569",linestyle="dashed"))
ax.text(5,4.28,"Verification chain: what is proved, what is checked, what remains open",
        ha="center",fontsize=11,fontweight="bold")
ax.text(5,0.92,"No formal bridge Lean -> C: correspondence is the 11-row table + entry-by-entry matrix comparison.\nRNG, floating-point exp and mixing time lie outside the proved statement.",
        ha="center",fontsize=9,color="#475569")
fig.tight_layout(); fig.savefig("fig-chain.pdf",bbox_inches="tight"); fig.savefig("fig-chain.png",dpi=200,bbox_inches="tight"); plt.close(fig)

# Fig B: withdrawn kernel bias (paper numbers) (Fig. 2 in the manuscript)
fig, axes = plt.subplots(1,2,figsize=(7.6,3.3),gridspec_kw={"width_ratios":[1,1.25]})
ax=axes[0]
vals=[0.423,0.752]; labels=["exact target\n(corrected kernel)","withdrawn\nclosure-add kernel"]
ax.bar(labels,vals,color=["#22c55e","#ef4444"],width=0.62)
for i,v in enumerate(vals): ax.text(i,v+0.02,f"{v:.3f}",ha="center",fontweight="bold",fontsize=11)
ax.set_ylim(0,0.9); ax.set_ylabel(r"stationary $\langle f_{\mathrm{ord}}\rangle$",fontsize=11)
ax.set_title(r"$N=7$, $\beta=0$: ordering fraction",fontsize=11.5)
ax.tick_params(labelsize=9.5); ax.grid(axis="y",alpha=0.3)
ax=axes[1]
N=[3,5,6,7]; bias=[0.094,0.235,0.287,0.329]
# N=4 was not enumerated: break the line instead of interpolating across it.
ax.plot(N[1:],bias[1:],"-",color="#ef4444",lw=2.2)
ax.plot(N,bias,"o",color="#ef4444",ms=7)
ax.axvspan(3.75,4.25,color="#94a3b8",alpha=0.18)
ax.annotate("N=4 not\nenumerated",(4,0.16),ha="center",va="center",fontsize=8.5,color="#475569")
for x,y in zip(N,bias): ax.annotate(f"{y:.3f}",(x,y),textcoords="offset points",xytext=(0,8),ha="center",fontsize=9.5)
ax.set_xlabel(r"$N$",fontsize=11); ax.set_ylabel(r"bias $\Delta\langle f_{\mathrm{ord}}\rangle$",fontsize=11)
ax.set_title(r"Bias growth, $\beta=0$ (exact enumeration)",fontsize=11.5)
ax.set_xticks([3,4,5,6,7]); ax.set_xlim(2.7,7.3); ax.set_ylim(0,0.4); ax.grid(alpha=0.3)
ax.tick_params(labelsize=9.5)
fig.tight_layout(); fig.savefig("fig-bias.pdf",bbox_inches="tight"); fig.savefig("fig-bias.png",dpi=200,bbox_inches="tight")
print("done")
