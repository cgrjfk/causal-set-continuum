#!/usr/bin/env python3
"""Figures for 'Screening Dynamics for a Manifold Phase in Causal Sets'.

Data provenance (checked against main.tex in this directory):
  * fig-conditional: Round 4 conditional-ensemble table
    (Sec. 'Round 4: the conditional ensemble'), hard window f in [0.08, 0.10].
  * fig-benchmark: dimension-estimator benchmark table
    (Sec. 'Single estimators and the minimal panel'), hard-fake AUC and FPR;
    cross-checked against benchmark_results.json
    (hidden_files/dimension-estimators-2026-12-24/data/), values agree
    after rounding to the table's precision.

Outputs fig-conditional.{pdf,png} and fig-benchmark.{pdf,png} next to
this script.  Colour-blind-friendly Okabe--Ito palette, plus hatching so
the series also differ in greyscale.
"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
matplotlib.rcParams["pdf.fonttype"] = 42  # Type 1 / TrueType, no Type 3
matplotlib.rcParams["ps.fonttype"] = 42
import matplotlib.pyplot as plt
import numpy as np

OUT = Path(__file__).resolve().parent

# Okabe-Ito palette
BLUE = "#0072B2"
ORANGE = "#E69F00"
VERMILLION = "#D55E00"
GREY = "#666666"

plt.rcParams.update(
    {
        "font.family": "serif",
        "font.size": 10,
        "axes.titlesize": 11,
        "axes.labelsize": 10,
        "xtick.labelsize": 10,
        "ytick.labelsize": 9,
        "legend.fontsize": 9,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.grid": True,
        "grid.color": "#CCCCCC",
        "grid.linewidth": 0.5,
        "grid.alpha": 0.7,
        "axes.axisbelow": True,
        "figure.dpi": 200,
        "savefig.bbox": "tight",
    }
)


def save(fig, stem):
    for ext in ("pdf", "png"):
        fig.savefig(OUT / f"{stem}.{ext}")
    plt.close(fig)
    print(f"wrote {stem}.pdf / {stem}.png")


def label_bars(ax, bars, fmt="{:.2f}", dy=0.02, fontsize=9):
    ymax = ax.get_ylim()[1]
    for bar in bars:
        h = bar.get_height()
        ax.text(
            bar.get_x() + bar.get_width() / 2,
            h + dy * ymax,
            fmt.format(h),
            ha="center",
            va="bottom",
            fontsize=fontsize,
        )


# ----------------------------------------------------------------------
# Figure 1: conditional ensemble at fixed f ~ 0.09 vs 4D sprinkling
# ----------------------------------------------------------------------
def fig_conditional():
    # Round 4 table in main.tex.  Height at N=64 is 2.59 +- 0.49;
    # N=128 height is quoted as approx. 2.0 (no error bar in the text).
    n_labels = ["$N=64$", "$N=128$"]
    height_cond = [2.59, 2.0]
    height_cond_err = [0.49, 0.0]
    height_calib = [4.2, 5.1]
    link_cond = [0.990, 1.000]
    link_calib = [0.757, 0.651]
    score_cond = [1.97, 3.8]  # median score_d4; strict-pass line is 1.5

    x = np.arange(2)
    w = 0.36
    fig, axes = plt.subplots(1, 3, figsize=(7.2, 2.9))

    # (a) height
    ax = axes[0]
    b1 = ax.bar(
        x - w / 2, height_cond, w, color=VERMILLION, hatch="//",
        edgecolor="black", linewidth=0.6,
        yerr=height_cond_err, capsize=4, error_kw={"linewidth": 1.0},
        label="Conditional typical (KR)",
    )
    b2 = ax.bar(
        x + w / 2, height_calib, w, color=BLUE,
        edgecolor="black", linewidth=0.6,
        label="4D sprinkling calibration",
    )
    ax.set_xticks(x, n_labels)
    ax.set_ylabel("Height")
    ax.set_title("(a) Height")
    ax.set_ylim(0, 6.2)
    # explicit labels: N=64 label sits above its error bar;
    # N=128 conditional height is approximate in the text
    ax.text(x[0] - w / 2, height_cond[0] + height_cond_err[0] + 0.12,
            "2.59", ha="center", va="bottom", fontsize=9)
    ax.text(x[1] - w / 2, height_cond[1] + 0.12,
            r"$\approx$2.0", ha="center", va="bottom", fontsize=9)
    label_bars(ax, b2, fmt="{:.1f}")

    # (b) link fraction
    ax = axes[1]
    b1 = ax.bar(
        x - w / 2, link_cond, w, color=VERMILLION, hatch="//",
        edgecolor="black", linewidth=0.6, label="Conditional typical (KR)",
    )
    b2 = ax.bar(
        x + w / 2, link_calib, w, color=BLUE,
        edgecolor="black", linewidth=0.6, label="4D sprinkling calibration",
    )
    ax.set_xticks(x, n_labels)
    ax.set_ylabel("Link fraction")
    ax.set_title("(b) Link fraction")
    ax.set_ylim(0, 1.18)
    label_bars(ax, b1, fmt="{:.3f}")
    label_bars(ax, b2, fmt="{:.3f}")

    # (c) panel score of the conditional typical configuration
    ax = axes[2]
    b1 = ax.bar(
        x, score_cond, 0.5, color=VERMILLION, hatch="//",
        edgecolor="black", linewidth=0.6, label="Conditional typical (KR)",
    )
    ax.axhline(1.5, color=GREY, linestyle="--", linewidth=1.2)
    ax.text(1.42, 1.58, "strict-pass line (1.5)", ha="right", va="bottom",
            fontsize=8.5, color=GREY)
    ax.set_xticks(x, n_labels)
    ax.set_ylabel(r"Median score$_{d4}$")
    ax.set_title(r"(c) Panel score$_{d4}$ (conditional)")
    ax.set_ylim(0, 4.6)
    for xi, v, lab in zip(x, score_cond, ["1.97", "3.8"]):
        ax.text(xi, v + 0.09, lab, ha="center", va="bottom", fontsize=9)

    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="upper center", ncol=2,
               frameon=False, bbox_to_anchor=(0.5, 1.06))
    fig.text(
        0.5, -0.04,
        r"$d_{\mathrm{int}}$: undefined (0% finite) for the conditional "
        r"ensemble at both $N$;  strict pass 0/4,800 hard-window snapshots.  "
        r"Ordering fraction pinned to $f\in[0.08,\,0.10]$.",
        ha="center", va="top", fontsize=9,
    )
    fig.tight_layout()
    save(fig, "fig-conditional")


# ----------------------------------------------------------------------
# Figure 2: dimension-estimator benchmark (hard fakes)
# ----------------------------------------------------------------------
def fig_benchmark():
    # Benchmark table in main.tex (AUC vs hard fakes, hard-fake FPR).
    # JSON cross-check (unrounded): d_mm 0.3550/0.9097, d_int 1/0,
    # d_mid 0.9994/0, ds_peak 0.8212/0.3194, height 1/0, link_frac 1/0,
    # old_panel 1/0, old+ds_peak 1/0.
    names = [
        r"$d_{\mathrm{MM}}$",
        r"$d_{\mathrm{int}}$",
        r"$d_{\mathrm{mid}}$",
        r"$d_s^{\mathrm{peak}}$",
        "height",
        "link\nfraction",
        "old panel\n(6 obs.)",
        "old panel\n+ peak",
        "minimal\npanel",
    ]
    # minimal panel: hard-fake AUC 1.000, FPR 0.00 (table in main.tex)
    auc = [0.355, 1.000, 0.999, 0.821, 1.000, 1.000, 1.000, 1.000, 1.000]
    fpr = [0.91, 0.00, 0.00, 0.32, 0.00, 0.00, 0.00, 0.00, 0.00]

    x = np.arange(len(names))
    w = 0.38
    fig, ax = plt.subplots(figsize=(7.6, 3.4))
    b1 = ax.bar(
        x - w / 2, auc, w, color=BLUE, edgecolor="black", linewidth=0.6,
        label="AUC vs hard fakes (higher is better)",
    )
    b2 = ax.bar(
        x + w / 2, fpr, w, color=ORANGE, hatch="\\\\",
        edgecolor="black", linewidth=0.6,
        label="Hard-fake FPR (lower is better)",
    )
    ax.axhline(0.5, color=GREY, linestyle="--", linewidth=1.0)
    ax.text(len(names) - 0.5, 0.52, "random AUC = 0.5", ha="right",
            va="bottom", fontsize=8.5, color=GREY)
    ax.set_xticks(x, names, fontsize=9)
    ax.set_ylabel("AUC / false-positive rate")
    ax.set_ylim(0, 1.18)
    ax.set_title("Dimension-estimator benchmark at $N=128$ (hard fakes)", pad=28)
    label_bars(ax, b1, fmt="{:.3f}", fontsize=8)
    # FPR labels, including explicit zeros so absent bars are unambiguous
    for bar, v in zip(b2, fpr):
        ax.text(bar.get_x() + bar.get_width() / 2, v + 0.02 * 1.18,
                f"{v:.2f}", ha="center", va="bottom", fontsize=8)
    ax.legend(loc="lower center", bbox_to_anchor=(0.5, 1.02), ncol=2, frameon=False)
    fig.tight_layout()
    save(fig, "fig-benchmark")


if __name__ == "__main__":
    fig_conditional()
    fig_benchmark()
