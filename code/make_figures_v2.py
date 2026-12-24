"""Publication-style redraw of all five paper figures from saved CSVs.

Presentation only: every plotted value comes from the same CSVs as the
original figures. Unified Okabe--Ito colourblind-friendly palette,
300 dpi, sized for REVTeX figure* (text width ~7 in).

HISTORICAL / NOT RUNNABLE AS-IS: this redraw targeted deleted paths
(~/workspace/causal-set-benchmark, paper-revised/, pt-run/) and its
C/D/E/PT panels plot WITHDRAWN orig-kernel data.  It refuses to run
unless --allow-historical-withdrawn is passed; then BASE is this
repository (override with --base <dir> or $CAUSAL_SET_REPO), outputs go
to <BASE>/figures-historical-v2/ (never over figures/), the
deleted pt-run figure is skipped if its CSV is absent, and withdrawn
panels are titled kernel=orig-withdrawn.
"""
import os
import sys
if "--allow-historical-withdrawn" not in sys.argv:
    sys.exit("HISTORICAL/WITHDRAWN: refusing to run; pass "
             "--allow-historical-withdrawn to reproduce explicitly "
             "(outputs to figures-historical-v2, titled "
             "kernel=orig-withdrawn)")
import shutil
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

_argv = sys.argv[1:]
BASE = (_argv[_argv.index("--base") + 1] if "--base" in _argv
        else os.environ.get(
            "CAUSAL_SET_REPO",
            os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
OUT = os.path.join(BASE, "figures-historical-v2")
os.makedirs(OUT, exist_ok=True)
print("WARNING: historical redraw of WITHDRAWN orig-kernel data "
      f"(kernel=orig-withdrawn); BASE={BASE} OUT={OUT}", file=sys.stderr)

# Okabe-Ito palette
OI = ["#0072B2", "#E69F00", "#009E73", "#D55E00", "#CC79A7",
      "#56B4E9", "#F0E442", "#000000"]
plt.rcParams.update({
    "figure.dpi": 300, "savefig.dpi": 300,
    "font.family": "DejaVu Sans", "font.size": 8.5,
    "axes.labelsize": 9, "axes.titlesize": 9,
    "xtick.labelsize": 8, "ytick.labelsize": 8,
    "legend.fontsize": 7.5, "legend.frameon": False,
    "axes.linewidth": 0.8, "lines.linewidth": 1.4,
    "lines.markersize": 4.5,
    "xtick.direction": "in", "ytick.direction": "in",
    "xtick.top": True, "ytick.right": True,
    "axes.grid": True, "grid.alpha": 0.25, "grid.linewidth": 0.5,
    "savefig.bbox": "tight", "savefig.pad_inches": 0.03,
})


def panel_labels(axes):
    for ax, lab in zip(np.ravel(axes), "abcdefghij"):
        ax.text(0.02, 0.96, f"({lab})", transform=ax.transAxes,
                va="top", ha="left", fontsize=9, fontweight="bold")


def save(fig, name):
    path = os.path.join(OUT, name)
    fig.savefig(path)
    plt.close(fig)
    print("wrote", path)
    return path


def fig_calibration():
    sa = pd.read_csv(f"{BASE}/data/a_calibration_summary.csv")
    fig, axes = plt.subplots(1, 3, figsize=(7.0, 2.55), sharex=True)
    markers = {2: "o", 3: "s", 4: "^"}
    cols = [("d_mm_mean", "d_mm_sem", r"$d_{\mathrm{MM}}$"),
            ("d_interval_mean", "d_interval_sem", r"$d_{\mathrm{int}}$"),
            ("ordering_fraction_mean", "ordering_fraction_sem",
             r"$f_{\mathrm{ord}}$")]
    for ax, (mean, sem, ylab) in zip(axes, cols):
        for i, (d, g) in enumerate(sa.groupby("d_true")):
            g = g.sort_values("N")
            ax.errorbar(g.N, g[mean], yerr=g[sem], marker=markers[int(d)],
                        color=OI[i], ecolor=OI[i], elinewidth=0.9,
                        capsize=2.5, label=f"true $d={int(d)}$")
            if "dimension" in ylab or "d_" in ylab:
                ax.axhline(d, ls=":", color="0.45", lw=0.8, zorder=0)
        ax.set_xscale("log", base=2)
        ax.set_xticks([128, 256, 512, 1024])
        ax.set_xticklabels(["128", "256", "512", "1024"])
        ax.set_xlabel(r"$N$")
        ax.set_ylabel(ylab)
    axes[0].set_ylim(1.75, 4.35)
    axes[1].set_ylim(1.75, 4.35)
    axes[2].set_ylim(0.02, 0.56)
    axes[0].legend(loc="center right", handlelength=1.6)
    panel_labels(axes)
    fig.tight_layout(w_pad=1.2)
    save(fig, "figA_calibration.png")
    # key-number check
    g = sa[sa.N == 1024].sort_values("d_true")
    print("A N=1024 d_mm:", np.round(g.d_mm_mean, 3).tolist(),
          "f:", np.round(g.ordering_fraction_mean, 3).tolist())


def fig_layered():
    raw = pd.read_csv(f"{BASE}/data/ab_raw.csv")
    sub = raw[raw.N == 1024]
    groups = [("A $d{=}2$", sub[(sub.experiment == "A") & (sub.d_true == 2)]),
              ("A $d{=}3$", sub[(sub.experiment == "A") & (sub.d_true == 3)]),
              ("A $d{=}4$", sub[(sub.experiment == "A") & (sub.d_true == 4)]),
              ("B $K{=}4$", sub[(sub.experiment == "B") & (sub.K == 4)]),
              ("B $K{=}8$", sub[(sub.experiment == "B") & (sub.K == 8)]),
              ("B $K{=}16$", sub[(sub.experiment == "B") & (sub.K == 16)]),
              ("B unbal.", sub[sub.experiment == "B_unbal"])]
    rng = np.random.default_rng(0)
    fig, axes = plt.subplots(1, 3, figsize=(7.0, 2.6))
    specs = [("ordering_fraction", r"$f_{\mathrm{ord}}$", None),
             ("d_mm", r"$d_{\mathrm{MM}}$", None),
             ("height_width", r"$h\,/\,w_{\mathrm{rank}}$", "log")]
    for ax, (col, ylab, yscale) in zip(axes, specs):
        vals = [g[col].astype(float).values for _, g in groups]
        bp = ax.boxplot(vals, patch_artist=True, showfliers=False,
                        widths=0.62,
                        medianprops=dict(color="black", lw=1.1),
                        whiskerprops=dict(lw=0.8), capprops=dict(lw=0.8),
                        boxprops=dict(lw=0.8))
        for i, patch in enumerate(bp["boxes"]):
            patch.set_facecolor(OI[0] if i < 3 else OI[3])
            patch.set_alpha(0.28)
            patch.set_edgecolor(OI[0] if i < 3 else OI[3])
        for i, v in enumerate(vals):
            x = rng.normal(i + 1, 0.055, size=len(v))
            ax.plot(x, v, ".", ms=3, color=OI[0] if i < 3 else OI[3],
                    alpha=0.55, zorder=3)
        ax.axvline(3.5, color="0.6", lw=0.7, ls="--")
        ax.set_xticks(range(1, 8))
        ax.set_xticklabels([n for n, _ in groups], fontsize=7.5, rotation=28, ha="right")
        ax.set_ylabel(ylab)
        if yscale:
            ax.set_yscale(yscale)
    axes[0].set_ylim(-0.04, 1.08)
    panel_labels(axes)
    fig.tight_layout(w_pad=1.2)
    save(fig, "figB_layered_vs_sprinkling.png")
    print("B f means:", [round(float(g.ordering_fraction.mean()), 3)
                          for _, g in groups])


def fig_beta_scan():
    pooled = pd.read_csv(f"{BASE}/data/c_cube_pooled.csv")
    chain = pd.read_csv(f"{BASE}/data/c_cube_by_chain.csv")
    fig, axes = plt.subplots(2, 2, figsize=(7.0, 4.9), sharex=True)
    Ns = sorted(pooled.N.unique())
    for i, N in enumerate(Ns):
        g = pooled[pooled.N == N].sort_values("beta")
        kw = dict(marker="o", color=OI[i], label=f"$N={N}$")
        axes[0, 0].plot(g.beta, g.action_density_mean_pooled, **kw)
        axes[0, 1].plot(g.beta, g.ordering_fraction_mean_pooled, **kw)
        axes[1, 0].plot(g.beta, g.snap_d_mm_mean, **kw)
        axes[1, 1].plot(
            g.beta, g.ordering_fraction_seed_diff_empty_minus_chain, **kw)
    for init, mk, lab in [("empty", "x", r"$N=256$ empty-init"),
                          ("chain", "+", r"$N=256$ chain-init")]:
        g = chain[(chain.N == 256) & (chain.init == init)].sort_values("beta")
        axes[0, 1].plot(g.beta, g.ordering_fraction_mean, mk, ms=8,
                        mew=1.6, ls="none", color="black", label=lab)
    axes[0, 0].set_ylabel(r"action density $S/N$ (pooled)")
    axes[0, 1].set_ylabel(r"$f_{\mathrm{ord}}$")
    axes[1, 0].set_ylabel(r"snapshot $d_{\mathrm{MM}}$")
    axes[1, 0].axhline(2, ls=":", color="0.45", lw=0.8)
    axes[1, 0].set_ylim(0.9, 1.75)
    axes[1, 1].axhline(0, color="0.45", lw=0.8)
    axes[1, 1].set_ylabel(r"$f_{\mathrm{empty}}-f_{\mathrm{chain}}$")
    for ax in axes[1]:
        ax.set_xlabel(r"$\beta$")
    for ax in axes.ravel():
        ax.set_xlim(-0.02, 0.82)
    axes[0, 0].legend(loc="upper left", ncol=2, handlelength=1.4,
                      columnspacing=0.9)
    axes[0, 1].legend(loc="lower left", ncol=2, handlelength=1.4,
                      columnspacing=0.9)
    panel_labels(axes)
    fig.tight_layout(w_pad=1.4, h_pad=0.8)
    fig.suptitle("Experiment C (kernel=orig-withdrawn)")
    save(fig, "figC_beta_scan.png")
    g = chain[(chain.N == 256) & (chain.beta == 0.8)]
    print("C N=256 beta=0.8 f by init:",
          g[["init", "ordering_fraction_mean"]].values.tolist())


def fig_rg():
    df = pd.read_csv(f"{BASE}/data/de_rg_summary.csv")
    labels = {"D_thinning_p0.5": ("thinning $p=1/2$", OI[0], "o"),
              "E_rank_stratified": ("rank-stratified", OI[3], "s")}
    fig, axes = plt.subplots(1, 3, figsize=(7.0, 2.55), sharex=True)
    for method, g in df.groupby("method"):
        g = g.sort_values("beta")
        lab, color, mk = labels.get(method, (method, "k", "o"))
        kw = dict(marker=mk, color=color, ecolor=color, elinewidth=0.9,
                  capsize=2.5, label=lab)
        axes[0].errorbar(g.beta, g.delta_ordering_fraction,
                         yerr=g.delta_ordering_fraction_se, **kw)
        axes[1].errorbar(g.beta, g.delta_d_mm, yerr=g.delta_d_mm_se, **kw)
        axes[2].plot(g.beta, g.normalized_displacement, marker=mk,
                     color=color, label=lab)
    for ax in axes[:2]:
        ax.axhline(0, color="0.45", lw=0.8)
        ax.ticklabel_format(axis="y", style="sci", scilimits=(-3, -3))
    axes[0].set_ylabel(r"$\Delta f_{\mathrm{ord}}$")
    axes[1].set_ylabel(r"$\Delta d_{\mathrm{MM}}$")
    axes[2].set_ylabel("normalized displacement")
    axes[2].set_yscale("log")
    for ax in axes:
        ax.set_xlabel(r"$\beta$")
        ax.set_xticks([0, 0.2, 0.4, 0.6, 0.8])
    axes[0].legend(loc="center left", handlelength=1.5)
    panel_labels(axes)
    fig.tight_layout(w_pad=1.4)
    fig.suptitle("Experiments D/E (kernel=orig-withdrawn)")
    save(fig, "figDE_rg_displacement.png")
    print("DE delta_f range:", df.delta_ordering_fraction.min(),
          df.delta_ordering_fraction.max())


def fig_pt():
    _pt = f"{BASE}/pt-run/data/pt_summary_by_init.csv"
    if not os.path.exists(_pt):
        print(f"skipping figPT: {_pt} absent (deleted historical path)",
              file=sys.stderr)
        return
    summ = pd.read_csv(_pt)
    Ns = sorted(summ.N.unique())
    fig, axes = plt.subplots(2, len(Ns), figsize=(7.0, 3.9),
                             sharex=True, sharey="row", squeeze=False)
    rows = [("ordering_fraction_mean", r"$f_{\mathrm{ord}}$"),
            ("action_density_mean", r"$S/N$")]
    styles = {"empty": dict(color=OI[0], marker="o", ls="-",
                            label="empty-init"),
              "chain": dict(color=OI[3], marker="s", ls="--",
                             label="chain-init")}
    for j, N in enumerate(Ns):
        for i, (col, ylab) in enumerate(rows):
            ax = axes[i][j]
            for init, kw in styles.items():
                g = summ[(summ.N == N) & (summ.init == init)] \
                    .sort_values("beta")
                ax.plot(g.beta, g[col], ms=2.6, lw=1.1, markevery=3, **kw)
            ax.axvspan(0.14, 0.16, color="0.75", alpha=0.35, lw=0)
            ax.set_xlim(0, 0.8)
            ax.set_xticks([0, 0.4, 0.8])
            if i == 0:
                ax.set_title(f"$N={N}$", fontsize=9)
            if j == 0:
                ax.set_ylabel(ylab)
            if i == 1:
                ax.set_xlabel(r"$\beta$")
    axes[0][0].set_ylim(0.38, 1.04)
    handles = [Line2D([], [], **{**styles[k], "ms": 4})
               for k in ("empty", "chain")]
    fig.legend(handles=handles, loc="upper center", ncol=2,
               bbox_to_anchor=(0.5, 1.015), handlelength=2.2)
    panel_labels(axes)
    fig.tight_layout(w_pad=0.7, h_pad=0.8)
    fig.suptitle("PT scan (kernel=orig-withdrawn)")
    save(fig, "figPT_beta_scan.png")
    g = summ[(summ.N == 256) & (summ.beta == 0.8)]
    print("PT N=256 beta=0.8 f by init:",
          g[["init", "ordering_fraction_mean"]].values.tolist())


if __name__ == "__main__":
    fig_calibration()
    fig_layered()
    fig_beta_scan()
    fig_rg()
    fig_pt()
    print("historical outputs in", OUT,
          "(not synced over figures/: withdrawn data)")
