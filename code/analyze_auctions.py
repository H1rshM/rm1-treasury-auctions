"""Summarize auction characteristics and compare published coverage within each date."""

from pathlib import Path

import matplotlib
matplotlib.use("Agg")  # A fresh machine can render the figure without a display.
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd


TABLES = Path("output/tables")
FIGURES = Path("output/figures")
GAP = "coverage_gap_13w_minus_26w"


def auction_characteristics(pairs):
    """One equally weighted auction per date for each maturity."""
    measures = [
        ("tendered_usd", "Tendered (USD bn)", 1_000_000_000),
        ("accepted_usd", "Accepted (USD bn)", 1_000_000_000),
        ("bid_to_cover", "Bid-to-cover ratio", 1),
    ]
    rows = []
    for term in (13, 26):
        for column, label, divisor in measures:
            values = pairs[f"{column}_{term}w"] / divisor
            rows.append({
                "weeks": term, "measure": label, "auctions": len(values),
                "mean": values.mean(), "p25": values.quantile(0.25),
                "median": values.median(), "p75": values.quantile(0.75),
            })
    return pd.DataFrame(rows)


def compare_dates(period, gap):
    # Keep ties in the denominator for both shares.
    n = len(gap)
    row = {"period": period, "dates": n, "median_gap": gap.median(), "mean_gap": gap.mean()}
    counts = {"higher_13w": (gap > 0).sum(), "higher_26w": (gap < 0).sum(),
              "tie": (gap == 0).sum()}
    assert sum(counts.values()) == n
    for label, count in counts.items():
        row[label] = count
        row[label + "_pct"] = 100 * count / n
    return row


def plot_distribution(gap):
    # Use integer hundredths to classify observations exactly at a bin boundary.
    cents = (gap * 100).round().astype(int)
    limit = ((cents.abs().max() + 9) // 10) * 10
    upper = np.arange(10, limit + 1, 10)
    fig, ax = plt.subplots(figsize=(7.1, 3.3), layout="constrained")
    n_plotted = 0
    for sign, color in [(-1, "#245776"), (1, "#ad6437")]:
        magnitude = sign * cents
        counts = [magnitude.between(end - 9, end).sum() for end in upper]
        centers = sign * (upper - 5) / 100
        ax.bar(centers, counts, width=0.095, color=color, zorder=3)
        n_plotted += sum(counts)
    ties = (cents == 0).sum()
    assert n_plotted + ties == len(gap)
    ax.axvline(0, color="#49525b", linewidth=0.9, zorder=2)
    ax.scatter(0, ties, s=44, marker="D", color="black", edgecolor="white", zorder=4)
    ax.text(0.03, 0.95, "26-week higher", color="#245776", transform=ax.transAxes, va="top")
    ax.text(0.97, 0.95, "13-week higher", color="#925129", transform=ax.transAxes,
            va="top", ha="right")
    ax.set_xlabel("Coverage gap (13-week minus 26-week)")
    ax.set_ylabel("Auction dates")
    ax.set_xlim(-limit / 100 - 0.02, limit / 100 + 0.02)
    ax.set_xticks(np.arange(-limit, limit + 1, 20) / 100)
    ax.set_ylim(0, ax.get_ylim()[1] * 1.12)
    ax.set_axisbelow(True)
    ax.grid(axis="y", color="#dbe1e4", linewidth=0.7)
    ax.spines[["top", "right"]].set_visible(False)
    # Omit the timestamp and fix SVG element identifiers for byte-identical rebuilds.
    with matplotlib.rc_context({"svg.hashsalt": "rm1-treasury-bills"}):
        fig.savefig(FIGURES / "figure1_gap_distribution.svg", metadata={"Date": None})
    plt.close(fig)


def main():
    pairs = pd.read_csv("data/derived/paired_auctions.csv", parse_dates=["auction_date"])
    TABLES.mkdir(parents=True, exist_ok=True)
    FIGURES.mkdir(parents=True, exist_ok=True)
    auction_characteristics(pairs).to_csv(TABLES / "table1_characteristics.csv",
                                          index=False, float_format="%.6f")

    annual = [compare_dates(year, group[GAP])
              for year, group in pairs.groupby(pairs["auction_date"].dt.year)]
    overall = compare_dates("All dates", pairs[GAP])
    assert sum(row["dates"] for row in annual) == overall["dates"]
    pd.DataFrame([overall, *annual]).to_csv(TABLES / "table2_paired_gaps.csv",
                                            index=False, float_format="%.6f")
    plot_distribution(pairs[GAP])


if __name__ == "__main__":
    main()
