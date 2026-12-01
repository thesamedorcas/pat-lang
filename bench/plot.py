import csv
import statistics
from collections import defaultdict

import matplotlib.pyplot as plt

INPUT = "bench/results.csv"
OUTPUT = "bench/baseline.png"
COLOUR = "#2a78d6"
INK = "#0b0b0b"
MUTED = "#52514e"


def load():
    runs = defaultdict(lambda: defaultdict(list))
    parameters = {}
    with open(INPUT) as f:
        for row in csv.DictReader(f):
            runs[row["benchmark"]][int(row["size"])].append(float(row["ms"]))
            parameters[row["benchmark"]] = row["parameter"]
    return runs, parameters


def main():
    runs, parameters = load()
    fig, axes = plt.subplots(5, 2, figsize=(10, 16), facecolor="white")
    for ax, (name, by_size) in zip(axes.flat, runs.items()):
        sizes = sorted(by_size)
        medians = [statistics.median(by_size[s]) for s in sizes]
        below = [m - min(by_size[s]) for m, s in zip(medians, sizes)]
        above = [max(by_size[s]) - m for m, s in zip(medians, sizes)]
        ax.errorbar(sizes, medians, yerr=[below, above], color=COLOUR, linewidth=2,
                    marker="o", markersize=6, capsize=3)
        ax.set_xticks(sizes, [f"{s:,}" for s in sizes])
        ax.set_title(name, color=INK, loc="left")
        ax.set_xlabel(parameters[name], color=MUTED)
        ax.set_ylabel("interpreter time (ms)", color=MUTED)
        ax.set_ylim(bottom=0)
        ax.grid(True, color="#e6e5e1", linewidth=0.8)
        ax.tick_params(colors=MUTED)
        for side in ("top", "right"):
            ax.spines[side].set_visible(False)
    fig.suptitle("Pat interpreter baseline: median of 5 runs, whiskers show min and max", color=INK)
    fig.tight_layout(rect=(0, 0, 1, 0.98))
    fig.savefig(OUTPUT, dpi=150)


if __name__ == "__main__":
    main()
