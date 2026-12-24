"""Regenerate fig-pipeline.pdf for the merged Lean pipeline paper.

The source figure (protocol paper) stated that the sampler theorem count
belonged to a companion manuscript; in the merged paper all three
formalised components are reported together, and the footer now states the
composition boundary instead.
"""
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch

plt.rcParams["pdf.fonttype"] = 42
plt.rcParams["font.family"] = "DejaVu Sans"

boxes = [
    ("Link 1: Protocol rules",
     "20 theorems\nrole separation,\nthreshold freezing\ndirect-routing guarantee",
     "#eef3f8", "#33506e"),
    ("Link 2: Screener",
     "36 theorems\npanel definitions\nfinite $d_{int}$ mandatory\nundefined $\\Rightarrow$ reject",
     "#eef3f8", "#33506e"),
    ("Link 3: Sampler",
     "122 theorems\ndetailed balance\n+ stationarity\nproved kernel matrix",
     "#e9f4f1", "#1f6f5c"),
    ("Link 4: Execution",
     "numerical evidence\nnegative result\nnot a theorem\nphysical conclusion",
     "#f2f2f2", "#555555"),
]

fig, ax = plt.subplots(figsize=(10.2, 2.55))
ax.set_xlim(0, 102)
ax.set_ylim(0, 25.5)
ax.axis("off")

w, h, y = 22.5, 17.5, 5.2
xs = [1.2, 27.0, 52.8, 78.6]
for (title, body, face, edge), x in zip(boxes, xs):
    ax.add_patch(FancyBboxPatch(
        (x, y), w, h,
        boxstyle="round,pad=0.25,rounding_size=0.9",
        facecolor=face, edgecolor=edge, linewidth=1.3))
    ax.text(x + w / 2, y + h - 2.6, title, ha="center", va="center",
            fontsize=10.5, fontweight="bold", color="#16324a")
    ax.text(x + w / 2, y + h / 2 - 2.1, body, ha="center", va="center",
            fontsize=9.3, color="#16324a", linespacing=1.45)

for x0, x1 in zip(xs[:-1], xs[1:]):
    ax.add_patch(FancyArrowPatch(
        (x0 + w + 0.5, y + h / 2), (x1 - 0.5, y + h / 2),
        arrowstyle="-|>", mutation_scale=13, linewidth=1.4, color="#33506e"))

ax.text(51, 2.2,
        "Component theorem counts (20 + 36 + 122); arrows are data flow, "
        "not a composition theorem.",
        ha="center", va="center", fontsize=9.3, style="italic", color="#44576a")

fig.savefig("fig-pipeline.pdf", bbox_inches="tight", pad_inches=0.04)
print("wrote fig-pipeline.pdf")
