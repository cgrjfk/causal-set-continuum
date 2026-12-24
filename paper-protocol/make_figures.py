#!/usr/bin/env python3
"""Figures for The Protocol as Code. Numbers checked against the manuscript:
protocol 20 theorems, sampler 122 (companion), screener 36; 56 new total."""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
import os

OUT = os.path.dirname(os.path.abspath(__file__))
plt.rcParams.update({"font.family": "DejaVu Sans", "svg.fonttype": "none"})

NAVY = "#1f3a5f"; TEAL = "#177e7a"; GREY = "#5a6570"; LIGHT = "#eef3f7"
AMBER = "#b7791f"; RED = "#b3261e"; GREEN = "#1e7a34"

def box(ax, x, y, w, h, title, lines, fc="white", ec=NAVY, tc=NAVY, fs=8.2):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.03",
                                fc=fc, ec=ec, lw=1.1))
    ax.text(x + w/2, y + h - 0.16, title, ha="center", va="top",
            fontsize=fs + 0.7, fontweight="bold", color=tc)
    ax.text(x + w/2, y + h - 0.42, "\n".join(lines), ha="center", va="top",
            fontsize=fs, color="#222222", linespacing=1.35)

def arrow(ax, p1, p2, color=NAVY, style="-", lw=1.3, rad=0.0, ls="-"):
    ax.add_patch(FancyArrowPatch(p1, p2, arrowstyle="-|>", mutation_scale=11,
                                 color=color, lw=lw, linestyle=ls,
                                 connectionstyle=f"arc3,rad={rad}",
                                 shrinkA=1, shrinkB=1))

# ---------- Figure 1: chain ----------
fig, ax = plt.subplots(figsize=(7.2, 1.95))
ax.set_xlim(0, 10); ax.set_ylim(0, 2.65); ax.axis("off")
boxes = [
    ("Link 1: Protocol rules", ["20 theorems", "role separation,", "threshold freezing", "direct-routing guarantee"], LIGHT, NAVY),
    ("Link 2: Sampler", ["122 theorems*", "detailed balance", "+ stationarity", "proved distribution"], "white", TEAL),
    ("Link 3: Screener", ["36 theorems", "panel definitions", "finite $d_{\\mathrm{int}}$ mandatory", "undefined $\\Rightarrow$ reject"], LIGHT, NAVY),
    ("Link 4: Execution", ["numerical evidence", "negative result", "not a theorem", "physical conclusion"], "#f4f4f4", GREY),
]
w, gap, y, h = 2.18, 0.28, 0.55, 1.50
for i, (t, lines, fc, ec) in enumerate(boxes):
    x = 0.12 + i * (w + gap)
    box(ax, x, y, w, h, t, lines, fc=fc, ec=ec, fs=7.8)
    if i < 3:
        arrow(ax, (x + w + 0.02, y + h/2), (x + w + gap - 0.02, y + h/2))
ax.text(5, 0.28, "56 new theorems in this paper (20 + 36);  *sampler count belongs to the companion manuscript.",
        ha="center", va="center", fontsize=7.6, color=GREY, style="italic")
fig.tight_layout(pad=0.25)
fig.savefig(os.path.join(OUT, "fig-chain.pdf"), bbox_inches="tight")
fig.savefig(os.path.join(OUT, "fig-chain.png"), dpi=300, bbox_inches="tight")
plt.close(fig)

# ---------- Figure 2: data flow ----------
fig, ax = plt.subplots(figsize=(7.2, 4.6))
ax.set_xlim(0, 10); ax.set_ylim(0, 6.55); ax.axis("off")

# raw + declare
box(ax, 0.15, 2.55, 1.55, 1.15, "Raw data", ["configurations", "trusted labelling", "declare*"], fc="#fff8e6", ec=AMBER, fs=7.6)
# three role types
box(ax, 2.35, 4.65, 2.05, 1.05, "CalibrationSet", ["sprinklings / controls"], fc=LIGHT, fs=7.8)
box(ax, 2.35, 3.15, 2.05, 1.05, "DiscoverySet", ["exploration only"], fc="white", ec=TEAL, fs=7.8)
box(ax, 2.35, 1.65, 2.05, 1.05, "HeldOutSet", ["final validation only"], fc="white", ec=TEAL, fs=7.8)
# frozen + outputs
box(ax, 5.55, 4.65, 2.0, 1.05, "FrozenThreshold", ["direct: smart", "constructor only"], fc=LIGHT, fs=7.8)
box(ax, 8.15, 4.65, 1.7, 1.05, "verdict", ["per configuration"], fc="white", fs=7.8)
box(ax, 8.15, 3.15, 1.7, 1.05, "explore", ["List Bool"], fc="white", ec=TEAL, fs=7.8)
box(ax, 8.15, 1.65, 1.7, 1.05, "evaluate", ["$f_{\\mathrm{cont}}$"], fc="white", ec=TEAL, fs=7.8)
box(ax, 5.55, 0.45, 2.0, 0.85, "bare Panel", ["unfrozen thresholds"], fc="#fdf0ef", ec=RED, fs=7.6)

# legal solid arrows
for yy in (5.18, 3.68, 2.18):
    arrow(ax, (1.72, 3.12), (2.32, yy), color=GREY, lw=1.0)
arrow(ax, (4.43, 5.18), (5.52, 5.18), color=GREEN)
ax.text(4.97, 5.40, "freezeThreshold", ha="center", fontsize=7.0, color=GREEN, bbox=dict(boxstyle="round,pad=0.18", fc="white", ec="none"))
arrow(ax, (7.58, 5.18), (8.12, 5.18), color=GREEN)
arrow(ax, (4.43, 3.68), (8.12, 3.68), color=GREEN, rad=-0.08)
arrow(ax, (4.43, 2.18), (8.12, 2.18), color=GREEN, rad=0.08)
# frozen threshold feeds explore/evaluate (thin grey)
arrow(ax, (6.9, 4.62), (8.55, 4.23), color=GREY, lw=0.9)
arrow(ax, (6.9, 4.62), (8.55, 2.73), color=GREY, lw=0.9, rad=0.12)

# direct violations: red dashed with X
def violation(p1, p2, label, lx, ly, rad=0.0, xpos=None):
    arrow(ax, p1, p2, color=RED, lw=1.1, ls=(0, (4, 2)), rad=rad)
    mx, my = xpos if xpos else ((p1[0]+p2[0])/2, (p1[1]+p2[1])/2)
    ax.text(mx, my, "✕", ha="center", va="center", fontsize=13, color=RED,
            fontweight="bold",
            bbox=dict(boxstyle="circle,pad=0.12", fc="white", ec="none"))
    ax.text(lx, ly, label, ha="center", va="center", fontsize=7.2, color=RED,
            bbox=dict(boxstyle="round,pad=0.22", fc="white", ec="none", alpha=0.9))

# X markers sit ON their red dashed curve, on segments clear of the green
# explore/evaluate arrows, so each X unambiguously blocks its own arrow.
violation((4.43, 2.45), (5.7, 4.62), "HeldOutSet to freeze:\ndirect type error", 4.95, 2.92, rad=0.18, xpos=(5.18, 3.32))
violation((7.58, 0.95), (8.35, 4.62), "bare Panel to verdict:\ndirect type error", 6.55, 1.78, rad=-0.12, xpos=(7.60, 1.62))

# residual extraction: amber dashed back to raw
arrow(ax, (2.75, 1.62), (1.05, 2.52), color=AMBER, lw=1.2, ls=(0, (5, 2)), rad=0.25)
ax.text(1.32, 1.50, "residual: explicit delta + cases\nunfolding extracts fields\n(reviewable, not prevented)",
        ha="center", va="center", fontsize=7.2, color=AMBER,
        bbox=dict(boxstyle="round,pad=0.25", fc="#fff8e6", ec=AMBER, lw=0.7))

ax.text(5, 6.38, "Solid green: legal direct typed flow    Red dashed \u2715: direct violation rejected    Amber dashed: residual extraction",
        ha="center", va="center", fontsize=7.6, color=GREY, style="italic")
ax.text(5, 6.08, "Solid grey: declare* labelling (left) and frozen-threshold input to explore/evaluate (right)",
        ha="center", va="center", fontsize=7.6, color=GREY, style="italic")
fig.tight_layout(pad=0.25)
fig.savefig(os.path.join(OUT, "fig-dataflow.pdf"), bbox_inches="tight")
fig.savefig(os.path.join(OUT, "fig-dataflow.png"), dpi=300, bbox_inches="tight")
plt.close(fig)
print("figures written")
