"""Redraw of all five paper figures in the ORIGINAL figure style, clearer.

The author preferred the original figures (make_figures.py) over the v2
journal-style redraw: bright default tab10 colours, a title on every
panel, visible grid, framed legends, large type.  v3 returns to that
look and fixes the original's defects only:

- 300 dpi (original: 150), thicker lines / bigger markers;
- type sized large relative to the figure so it stays readable both
  in the REVTeX figure* (scaled to ~7 in) and on a phone;
- figC snapshot d_MM panel y-range tightened to the data (original
  0-8 flattened the curves);
- legends placed so they do not cover the data;
- figPT keeps the caption-consistent two rows (f_ord, S/N) and the
  transition-front shading from v2, in original style.

Presentation only: every plotted value comes from the same CSVs as
the original and v2 figures; key numbers are printed for checking.

HISTORICAL / NOT RUNNABLE AS-IS: this redraw targeted deleted paths
(~/workspace/causal-set-benchmark, paper-revised/, pt-run/) and its
C/D/E/PT panels plot WITHDRAWN orig-kernel data.  It refuses to run
unless --allow-historical-withdrawn is passed; then BASE is this
repository (override with --base <dir> or $CAUSAL_SET_REPO), outputs go
to <BASE>/figures-historical-v3/ (never over figures/), the
deleted pt-run figure is skipped if its CSV is absent, and withdrawn
panels are titled kernel=orig-withdrawn.
"""
import os
import sys
if "--allow-historical-withdrawn" not in sys.argv:
    sys.exit("HISTORICAL/WITHDRAWN: refusing to run; pass "
             "--allow-historical-withdrawn to reproduce explicitly "
             "(outputs to figures-historical-v3, titled "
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
OUT = os.path.join(BASE, "figures-historical-v3")
os.makedirs(OUT, exist_ok=True)
print("WARNING: historical redraw of WITHDRAWN orig-kernel data "
      f"(kernel=orig-withdrawn); BASE={BASE} OUT={OUT}", file=sys.stderr)

# Original style: matplotlib default tab10, panel titles, grid alpha 0.3,
# framed legends -- but larger type and heavier lines than the original.
plt.rcParams.update({
    "figure.dpi": 300, "savefig.dpi": 300,
    "font.family": "DejaVu Sans", "font.size": 13,
    "axes.labelsize": 13.5, "axes.titlesize": 14,
    "axes.titleweight": "bold",
    "xtick.labelsize": 12, "ytick.labelsize": 12,
    "legend.fontsize": 11, "legend.framealpha": 0.92,
    "axes.linewidth": 1.0, "lines.linewidth": 2.4,
    "lines.markersize": 7,
    "axes.grid": True, "grid.alpha": 0.3, "grid.linewidth": 0.7,
    "savefig.bbox": "tight", "savefig.pad_inches": 0.05,
})
TAB = plt.rcParams["axes.prop_cycle"].by_key()["color"]


def save(fig, name):
    path = os.path.join(OUT, name)
    fig.savefig(path)
    plt.close(fig)
    print("wrote", path)
    return path


def fig_calibration():
    sa = pd.read_csv(f"{BASE}/data/a_calibration_summary.csv")
    fig, axes = plt.subplots(1, 3, figsize=(10.5, 3.9), sharex=True)
    markers = {2: "o", 3: "s", 4: "^"}
    cols = [("d_mm_mean", "d_mm_sem", "Myrheim-Meyer dimension",
             "estimated dimension"),
            ("d_interval_mean", "d_interval_sem",
             "Interval dimension estimator", "estimated dimension"),
            ("ordering_fraction_mean", "ordering_fraction_sem",
             "Ordering fraction", "ordering fraction")]
    for ax, (mean, sem, title, ylab) in zip(axes, cols):
        for i, (d, g) in enumerate(sa.groupby("d_true")):
            g = g.sort_values("N")
            ax.errorbar(g.N, g[mean], yerr=g[sem], marker=markers[int(d)],
                        color=TAB[i], ecolor=TAB[i], elinewidth=1.2,
                        capsize=4, capthick=1.2, label=f"true d={int(d)}")
            if "dimension" in title:
                ax.axhline(d, ls=":", color="gray", lw=1.1, zorder=0)
        ax.set_xscale("log", base=2)
        ax.set_xticks([128, 256, 512, 1024])
        ax.set_xticklabels(["128", "256", "512", "1024"])
        ax.set_xlabel("N")
        ax.set_ylabel(ylab)
        ax.set_title(title)
    handles, labels_ = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels_, loc="upper center", ncol=3,
               bbox_to_anchor=(0.5, 1.06))
    axes[0].set_ylim(1.7, 4.4)
    axes[1].set_ylim(1.7, 4.4)
    axes[2].set_ylim(0.0, 0.58)
    fig.tight_layout(w_pad=1.6)
    save(fig, "figA_calibration.png")
    g = sa[sa.N == 1024].sort_values("d_true")
    print("A N=1024 d_mm:", np.round(g.d_mm_mean, 3).tolist(),
          "f:", np.round(g.ordering_fraction_mean, 3).tolist())


def fig_layered():
    raw = pd.read_csv(f"{BASE}/data/ab_raw.csv")
    sub = raw[raw.N == 1024]
    groups = [("A d=2", sub[(sub.experiment == "A") & (sub.d_true == 2)]),
              ("A d=3", sub[(sub.experiment == "A") & (sub.d_true == 3)]),
              ("A d=4", sub[(sub.experiment == "A") & (sub.d_true == 4)]),
              ("B K=4", sub[(sub.experiment == "B") & (sub.K == 4)]),
              ("B K=8", sub[(sub.experiment == "B") & (sub.K == 8)]),
              ("B K=16", sub[(sub.experiment == "B") & (sub.K == 16)]),
              ("B unbal", sub[sub.experiment == "B_unbal"])]
    rng = np.random.default_rng(0)
    fig, axes = plt.subplots(1, 3, figsize=(10.5, 4.1))
    specs = [("ordering_fraction", "Ordering fraction (N=1024)",
              "ordering fraction", None),
             ("d_mm", "MM dimension (N=1024)", "MM dimension", None),
             ("height_width", "Height / rank width (N=1024)",
              "height / rank width", "log")]
    for ax, (col, title, ylab, yscale) in zip(axes, specs):
        vals = [g[col].astype(float).values for _, g in groups]
        bp = ax.boxplot(vals, patch_artist=True, showfliers=False,
                        widths=0.62,
                        medianprops=dict(color="black", lw=1.8),
                        whiskerprops=dict(lw=1.2), capprops=dict(lw=1.2),
                        boxprops=dict(lw=1.2))
        for i, patch in enumerate(bp["boxes"]):
            c = TAB[0] if i < 3 else TAB[1]  # sprinkling blue, layered orange
            patch.set_facecolor(c)
            patch.set_alpha(0.35)
            patch.set_edgecolor(c)
        for i, v in enumerate(vals):
            x = rng.normal(i + 1, 0.055, size=len(v))
            ax.plot(x, v, ".", ms=5, color=TAB[0] if i < 3 else TAB[1],
                    alpha=0.6, zorder=3)
        ax.axvline(3.5, color="gray", lw=1.0, ls="--")
        ax.set_xticks(range(1, 8))
        ax.set_xticklabels([n for n, _ in groups], rotation=30, ha="right")
        ax.set_title(title)
        ax.set_ylabel(ylab)
        ax.grid(alpha=0.3, axis="y")
        if yscale:
            ax.set_yscale(yscale)
    axes[0].set_ylim(-0.05, 1.08)
    handles = [Line2D([], [], marker="s", ls="none", ms=11,
                      markerfacecolor=TAB[0], markeredgecolor=TAB[0],
                      alpha=0.6, label="sprinkling (A)"),
               Line2D([], [], marker="s", ls="none", ms=11,
                      markerfacecolor=TAB[1], markeredgecolor=TAB[1],
                      alpha=0.6, label="layered (B)")]
    axes[0].legend(handles=handles, loc="upper left")
    fig.tight_layout(w_pad=1.6)
    save(fig, "figB_layered_vs_sprinkling.png")
    print("B f means:", [round(float(g.ordering_fraction.mean()), 3)
                          for _, g in groups])


def fig_beta_scan():
    pooled = pd.read_csv(f"{BASE}/data/c_cube_pooled.csv")
    chain = pd.read_csv(f"{BASE}/data/c_cube_by_chain.csv")
    fig, axes = plt.subplots(2, 2, figsize=(10.5, 7.6), sharex=True)
    Ns = sorted(pooled.N.unique())
    for i, N in enumerate(Ns):
        g = pooled[pooled.N == N].sort_values("beta")
        kw = dict(marker="o", color=TAB[i], label=f"N={N}")
        axes[0, 0].plot(g.beta, g.action_density_mean_pooled, **kw)
        axes[0, 1].plot(g.beta, g.ordering_fraction_mean_pooled, **kw)
        axes[1, 0].plot(g.beta, g.snap_d_mm_mean, **kw)
        axes[1, 1].plot(
            g.beta, g.ordering_fraction_seed_diff_empty_minus_chain, **kw)
    for init, mk in [("empty", "x"), ("chain", "+")]:
        g = chain[(chain.N == 256) & (chain.init == init)].sort_values("beta")
        axes[0, 1].plot(g.beta, g.ordering_fraction_mean, mk, ms=11,
                        mew=2.2, ls="none", color="black",
                        label=f"N=256 {init}-init")
    axes[0, 0].set_ylabel("action density S/N")
    axes[0, 0].set_title("BDG(2) action density (pooled seeds)")
    axes[0, 1].set_ylim(0.34, 1.03)
    axes[0, 1].set_ylabel("ordering fraction")
    axes[0, 1].set_title("Ordering fraction")
    axes[1, 0].set_ylabel("snapshot MM dimension")
    axes[1, 0].set_title("MM dimension (snapshots)")
    axes[1, 0].axhline(2, ls=":", color="gray", lw=1.1)
    axes[1, 0].set_ylim(0.9, 1.8)  # original 0-8 flattened the curves
    axes[1, 1].axhline(0, color="gray", lw=1.0)
    axes[1, 1].set_ylabel("f(empty-init) - f(chain-init)")
    axes[1, 1].set_title("Seed hysteresis diagnostic")
    for ax in axes.ravel():
        ax.set_xlabel(r"$\beta$")
        ax.set_xlim(-0.02, 0.82)
        ax.legend(fontsize=10, ncol=2, loc="best")
    fig.tight_layout(w_pad=1.6, h_pad=1.2)
    fig.suptitle("Experiment C (kernel=orig-withdrawn)")
    save(fig, "figC_beta_scan.png")
    g = chain[(chain.N == 256) & (chain.beta == 0.8)]
    print("C N=256 beta=0.8 f by init:",
          g[["init", "ordering_fraction_mean"]].values.tolist())


def fig_rg():
    df = pd.read_csv(f"{BASE}/data/de_rg_summary.csv")
    labels = {"D_thinning_p0.5": ("thinning p=1/2", TAB[0], "o"),
              "E_rank_stratified": ("rank-stratified", TAB[1], "s")}
    fig, axes = plt.subplots(1, 3, figsize=(10.5, 3.9), sharex=True)
    for method, g in df.groupby("method"):
        g = g.sort_values("beta")
        lab, color, mk = labels.get(method, (method, "k", "o"))
        kw = dict(marker=mk, color=color, ecolor=color, elinewidth=1.2,
                  capsize=4, capthick=1.2, label=lab)
        axes[0].errorbar(g.beta, g.delta_ordering_fraction,
                         yerr=g.delta_ordering_fraction_se, **kw)
        axes[1].errorbar(g.beta, g.delta_d_mm, yerr=g.delta_d_mm_se, **kw)
        axes[2].plot(g.beta, g.normalized_displacement, marker=mk,
                     color=color, label=lab)
    for ax in axes[:2]:
        ax.axhline(0, color="gray", lw=1.0)
        ax.ticklabel_format(axis="y", style="sci", scilimits=(-3, -3))
    axes[0].set_title("Delta ordering fraction")
    axes[0].set_ylabel(r"$\Delta$ ordering fraction")
    axes[1].set_title("Delta MM dimension")
    axes[1].set_ylabel(r"$\Delta$ MM dimension")
    axes[2].set_title("Normalized displacement norm")
    axes[2].set_ylabel("normalized displacement")
    axes[2].set_yscale("log")
    for ax in axes:
        ax.set_xlabel(r"$\beta$")
        ax.set_xticks([0, 0.2, 0.4, 0.6, 0.8])
        ax.legend(loc="best")
    axes[0].legend(loc="center", bbox_to_anchor=(0.42, 0.40))
    fig.tight_layout(w_pad=1.6)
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
    fig, axes = plt.subplots(2, len(Ns), figsize=(10.5, 5.6),
                             sharex=True, sharey="row", squeeze=False)
    rows = [("ordering_fraction_mean", "ordering fraction"),
            ("action_density_mean", "action density S/N")]
    styles = {"empty": dict(color=TAB[0], marker="o", ls="-",
                            label="empty-init"),
              "chain": dict(color=TAB[3], marker="s", ls="--",
                             label="chain-init")}
    for j, N in enumerate(Ns):
        for i, (col, ylab) in enumerate(rows):
            ax = axes[i][j]
            for init, kw in styles.items():
                g = summ[(summ.N == N) & (summ.init == init)] \
                    .sort_values("beta")
                ax.plot(g.beta, g[col], ms=4.5, lw=2.0, markevery=6, **kw)
            ax.axvspan(0.14, 0.16, color="gray", alpha=0.3, lw=0)
            ax.set_xlim(0, 0.8)
            ax.set_xticks([0, 0.4, 0.8])
            if i == 0:
                ax.set_title(f"N={N}")
            if j == 0:
                ax.set_ylabel(ylab)
            if i == 1:
                ax.set_xlabel(r"$\beta$")
    axes[0][0].set_ylim(0.35, 1.05)
    handles = [Line2D([], [], **{**styles[k], "ms": 7, "lw": 2.4})
               for k in ("empty", "chain")]
    handles.append(Line2D([], [], color="gray", lw=8, alpha=0.3,
                          label="transition front"))
    fig.legend(handles=handles, loc="upper center", ncol=3,
               bbox_to_anchor=(0.5, 1.055))
    fig.tight_layout(w_pad=1.0, h_pad=1.0)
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
