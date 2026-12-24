"""WITHDRAWN: this script drives the original closure-add kernel
(code/mcmc.c), which is irreversible and does NOT satisfy detailed
balance.  Its dynamical results are withdrawn; do not use for
production and do not overwrite current artifacts with its output.
Refuses to run unless --allow-withdrawn-kernel is passed explicitly;
every artifact it then writes is labelled kernel=orig-withdrawn.
Corrected kernel: fix-run/code/fix.c --mode addable.

Figures for Experiments A-E from saved CSVs (C/D/E panels show
withdrawn-kernel data and are titled kernel=orig-withdrawn)."""
import argparse
import os
import sys
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

OUT_DIR = "figures"  # set from --out-dir in main guard below
plt.rcParams.update({"figure.dpi": 150, "font.size": 9})


def fig_calibration():
    sa = pd.read_csv("data/a_calibration_summary.csv")
    fig, axes = plt.subplots(1, 3, figsize=(11, 3.4), sharex=True)
    for d, g in sa.groupby("d_true"):
        g = g.sort_values("N")
        axes[0].errorbar(g.N, g.d_mm_mean, yerr=g.d_mm_sem, marker="o",
                         capsize=3, label=f"true d={int(d)}")
        axes[0].axhline(d, ls=":", color="gray", lw=0.8)
        axes[1].errorbar(g.N, g.d_interval_mean, yerr=g.d_interval_sem,
                         marker="s", capsize=3, label=f"true d={int(d)}")
        axes[1].axhline(d, ls=":", color="gray", lw=0.8)
        axes[2].errorbar(g.N, g.ordering_fraction_mean,
                         yerr=g.ordering_fraction_sem, marker="^",
                         capsize=3, label=f"true d={int(d)}")
    axes[0].set_title("Myrheim-Meyer dimension")
    axes[1].set_title("Interval dimension estimator")
    axes[2].set_title("Ordering fraction")
    for ax in axes:
        ax.set_xscale("log", base=2)
        ax.set_xlabel("N")
        ax.grid(alpha=0.3)
        ax.legend()
    axes[0].set_ylabel("estimated dimension")
    fig.tight_layout()
    fig.savefig(os.path.join(OUT_DIR, "figA_calibration.png"))
    plt.close(fig)


def fig_layered():
    raw = pd.read_csv("data/ab_raw.csv")
    sub = raw[raw.N == 1024]
    groups = [("A d=2", sub[(sub.experiment == "A") & (sub.d_true == 2)]),
              ("A d=3", sub[(sub.experiment == "A") & (sub.d_true == 3)]),
              ("A d=4", sub[(sub.experiment == "A") & (sub.d_true == 4)]),
              ("B K=4", sub[(sub.experiment == "B") & (sub.K == 4)]),
              ("B K=8", sub[(sub.experiment == "B") & (sub.K == 8)]),
              ("B K=16", sub[(sub.experiment == "B") & (sub.K == 16)]),
              ("B unbal", sub[sub.experiment == "B_unbal"])]
    fig, axes = plt.subplots(1, 3, figsize=(11, 3.4))
    for ax, col, title in [(axes[0], "ordering_fraction", "Ordering fraction"),
                           (axes[1], "d_mm", "MM dimension"),
                           (axes[2], "height_width", "Height / rank width")]:
        vals = [g[col].astype(float).values for _, g in groups]
        ax.boxplot(vals, labels=[n for n, _ in groups], showfliers=False)
        ax.set_title(f"{title} (N=1024)")
        ax.tick_params(axis="x", rotation=30)
        ax.grid(alpha=0.3, axis="y")
    axes[2].set_yscale("log")
    fig.tight_layout()
    fig.savefig(os.path.join(OUT_DIR, "figB_layered_vs_sprinkling.png"))
    plt.close(fig)


def fig_beta_scan():
    pooled = pd.read_csv("data/c_cube_pooled.csv")
    chain = pd.read_csv("data/c_cube_by_chain.csv")
    fig, axes = plt.subplots(2, 2, figsize=(10, 7), sharex=True)
    for N, g in pooled.groupby("N"):
        g = g.sort_values("beta")
        axes[0, 0].plot(g.beta, g.action_density_mean_pooled, marker="o", label=f"N={N}")
        axes[0, 1].plot(g.beta, g.ordering_fraction_mean_pooled, marker="o", label=f"N={N}")
        axes[1, 0].plot(g.beta, g.snap_d_mm_mean, marker="o", label=f"N={N}")
        axes[1, 1].plot(g.beta, g.ordering_fraction_seed_diff_empty_minus_chain,
                        marker="o", label=f"N={N}")
    # individual chains (empty vs chain init) for ordering fraction, largest N
    for init, mk in [("empty", "x"), ("chain", "+")]:
        g = chain[(chain.N == 256) & (chain.init == init)].sort_values("beta")
        axes[0, 1].plot(g.beta, g.ordering_fraction_mean, mk, ms=9, ls="none",
                        color="black", label=f"N=256 {init}-init")
    axes[0, 0].set_ylabel("action density S/N")
    axes[0, 0].set_title("BDG(2) action density (pooled seeds)")
    fig.suptitle("Experiment C (kernel=orig-withdrawn)")
    axes[0, 1].set_ylabel("ordering fraction")
    axes[0, 1].set_title("Ordering fraction")
    axes[1, 0].set_ylabel("snapshot MM dimension")
    axes[1, 0].set_title("MM dimension (snapshots)")
    axes[1, 0].set_ylim(0, 8)
    axes[1, 1].axhline(0, color="gray", lw=0.8)
    axes[1, 1].set_ylabel("f(empty-init) - f(chain-init)")
    axes[1, 1].set_title("Seed hysteresis diagnostic")
    for ax in axes.ravel():
        ax.set_xlabel("beta")
        ax.grid(alpha=0.3)
        ax.legend(fontsize=7, ncol=2)
    fig.tight_layout()
    fig.savefig(os.path.join(OUT_DIR, "figC_beta_scan.png"))
    plt.close(fig)


def fig_rg():
    if not os.path.exists("data/de_rg_summary.csv"):
        return
    df = pd.read_csv("data/de_rg_summary.csv")
    fig, axes = plt.subplots(1, 3, figsize=(11, 3.4), sharex=True)
    for (method), g in df.groupby("method"):
        g = g.sort_values("beta")
        axes[0].errorbar(g.beta, g.delta_ordering_fraction,
                         yerr=g.delta_ordering_fraction_se, marker="o",
                         capsize=3, label=method)
        axes[1].errorbar(g.beta, g.delta_d_mm, yerr=g.delta_d_mm_se,
                         marker="o", capsize=3, label=method)
        axes[2].plot(g.beta, g.normalized_displacement, marker="o", label=method)
    axes[0].axhline(0, color="gray", lw=0.8)
    axes[1].axhline(0, color="gray", lw=0.8)
    axes[0].set_title("Delta ordering fraction")
    axes[1].set_title("Delta MM dimension")
    axes[2].set_title("Normalized displacement norm")
    fig.suptitle("Experiments D/E (kernel=orig-withdrawn)")
    for ax in axes:
        ax.set_xlabel("beta")
        ax.grid(alpha=0.3)
        ax.legend()
    fig.tight_layout()
    fig.savefig(os.path.join(OUT_DIR, "figDE_rg_displacement.png"))
    plt.close(fig)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--allow-withdrawn-kernel", action="store_true",
                    help="required: C/D/E figures plot withdrawn-kernel "
                         "data (titled kernel=orig-withdrawn)")
    ap.add_argument("--out-dir", default="figures",
                    help="output directory (default: figures/; point "
                         "elsewhere to avoid overwriting current figures)")
    args = ap.parse_args()
    if not args.allow_withdrawn_kernel:
        ap.error("WITHDRAWN kernel data: refusing to overwrite figures; "
                 "pass --allow-withdrawn-kernel (and preferably "
                 "--out-dir <scratch>) to reproduce explicitly")
    OUT_DIR = args.out_dir
    os.makedirs(OUT_DIR, exist_ok=True)
    print("WARNING: plotting WITHDRAWN orig-kernel data "
          "(kernel=orig-withdrawn)", file=sys.stderr)
    fig_calibration()
    fig_layered()
    if os.path.exists("data/c_cube_pooled.csv"):
        fig_beta_scan()
    fig_rg()
    print(sorted(os.listdir(OUT_DIR)))
