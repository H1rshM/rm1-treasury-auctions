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
    """Compare maturities within each date, keeping ties in all share denominators."""
    n = len(gap)
    row = {"period": period, "dates": n, "median_gap": gap.median(), "mean_gap": gap.mean()}
    counts = {"higher_13w": (gap > 0).sum(), "higher_26w": (gap < 0).sum(),
              "tie": (gap == 0).sum()}
    assert sum(counts.values()) == n
    for label, count in counts.items():
        row[label] = count
        row[label + "_pct"] = 100 * count / n
    return row


def compare_auction_conditions(pairs, overall):
    """Compare each auction feature separately; the subsets can overlap."""
    same_offering = pairs["offering_usd_13w"].eq(pairs["offering_usd_26w"])
    same_deadline = pairs["competitive_close_et_13w"].eq(pairs["competitive_close_et_26w"])
    both_reopenings = pairs["reopening_13w"].eq("Yes") & pairs["reopening_26w"].eq("Yes")
    subsets = [
        ("Same announced offering size", same_offering),
        ("Same competitive bidding deadline", same_deadline),
        ("Both auctions were reopenings", both_reopenings),
    ]
    rows = [overall]
    for label, keep in subsets:
        rows.append(compare_dates(label, pairs.loc[keep, GAP]))
    fields = ["period", "dates", "higher_26w", "higher_26w_pct", "median_gap"]
    return pd.DataFrame(rows, columns=fields).rename(columns={"period": "comparison"})


def summarize_pairs(pairs):
    """Quantities used in the text, computed here so the paper only formats results."""
    gap = pairs[GAP]
    more_bids_short = pairs["tendered_usd_13w"] > pairs["tendered_usd_26w"]
    more_bids_but_lower_coverage_13w = more_bids_short & (gap < 0)

    # Keep the published ratios as the main measure. Check their two-decimal precision
    # separately using ratios from the tendered and accepted dollar amounts.
    short = pairs["tendered_usd_13w"] / pairs["accepted_usd_13w"]
    long = pairs["tendered_usd_26w"] / pairs["accepted_usd_26w"]
    unrounded_gap = short - long
    return {
        "excluded_by_exact_days": (pairs["term_days_13w"] != 91).sum() + (pairs["term_days_26w"] != 182).sum(),
        "within_ten_cents": (gap.abs() <= 0.10).sum(),
        "p25_gap": gap.quantile(0.25),
        "p75_gap": gap.quantile(0.75),
        "more_13w_bids_higher_26w_coverage": more_bids_but_lower_coverage_13w.sum(),
        "share_pct_more_13w_bids_higher_26w_coverage": 100 * more_bids_but_lower_coverage_13w.mean(),
        "published_ties_higher_13w_unrounded": ((gap == 0) & (unrounded_gap > 0)).sum(),
        "higher_26w_unrounded": (unrounded_gap < 0).sum(),
        "median_gap_unrounded": unrounded_gap.median(),
    }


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
    ax.set_xlabel("13-week minus 26-week coverage (dollars bid per dollar accepted)")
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

    summary = summarize_pairs(pairs)
    pd.DataFrame([summary]).to_csv("data/derived/paired_summary.csv", index=False, float_format="%.9f")
    annual = [compare_dates(year, group[GAP])
              for year, group in pairs.groupby(pairs["auction_date"].dt.year)]
    overall = compare_dates("All dates", pairs[GAP])
    assert sum(row["dates"] for row in annual) == overall["dates"]
    pd.DataFrame([overall, *annual]).to_csv(TABLES / "table2_paired_gaps.csv",
                                            index=False, float_format="%.6f")
    compare_auction_conditions(pairs, overall).to_csv(
        TABLES / "table3_auction_conditions.csv", index=False, float_format="%.6f"
    )
    plot_distribution(pairs[GAP])


if __name__ == "__main__":
    main()
