"""Summarize auction characteristics and compare published coverage within each date."""

from pathlib import Path

import matplotlib
matplotlib.use("Agg")  # A fresh machine can render the figure without a display.
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
import numpy as np
import pandas as pd


TABLES = Path("output/tables")
FIGURES = Path("output/figures")
GAP = "coverage_gap_13w_minus_26w"
BLUE = "#245776"  # 26-week
ORANGE = "#ad6437"  # 13-week
INK = "#26343c"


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
        ("Different announced offering sizes", ~same_offering),
        ("Same competitive bidding deadline", same_deadline),
        ("Different competitive bidding deadlines", ~same_deadline),
        ("Both auctions were reopenings", both_reopenings),
        ("Not both reopenings", ~both_reopenings),
        ("All three conditions", same_offering & same_deadline & both_reopenings),
    ]
    rows = [overall]
    for mask in (same_offering, same_deadline, both_reopenings):
        assert not mask.isna().any() and mask.any() and (~mask).any()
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
    exact = pairs["term_days_13w"].eq(91) & pairs["term_days_26w"].eq(182)
    equal = pairs["offering_usd_13w"].eq(pairs["offering_usd_26w"])
    size_gap = pairs["offering_usd_13w"] - pairs["offering_usd_26w"]
    short_ids, long_ids = set(pairs.cusip_13w), set(pairs.cusip_26w)
    assert exact.any() and equal.any()
    return {
        "distinct_cusips": len(short_ids | long_ids),
        "shared_cusips": len(short_ids & long_ids),
        "larger_short_offering": (size_gap > 0).sum(),
        "larger_long_offering": (size_gap < 0).sum(),
        "equal_offering_years": ", ".join(map(str, sorted(pairs.loc[equal, "auction_date"].dt.year.unique()))),
        "short_reopenings": pairs.reopening_13w.eq("Yes").sum(),
        "long_reopenings": pairs.reopening_26w.eq("Yes").sum(),
        "exact_pairs": exact.sum(),
        "exact_higher_26w": (gap[exact] < 0).sum(),
        "exact_median_gap": gap[exact].median(),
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


def style(ax):
    ax.set_axisbelow(True)
    ax.grid(axis='y', color='#dce3e7', linewidth=.7)
    ax.spines[['top', 'right']].set_visible(False)
    ax.spines[['left', 'bottom']].set_color('#9aa6ad')
    ax.tick_params(length=3, color='#9aa6ad', labelcolor=INK)


def save(fig, name):
    # Stable SVG identifiers and no creation timestamp for reproducible output.
    with matplotlib.rc_context({'svg.hashsalt': 'rm1-stage2'}):
        fig.savefig(FIGURES / (name + '.svg'), metadata={'Date': None})
    plt.close(fig)


def date_axis(ax, dates):
    ax.set_xlim(dates.min() - pd.Timedelta(days=15), dates.max() + pd.Timedelta(days=15))
    ax.set_xticks(pd.date_range(f'{dates.min().year}-01-01', f'{dates.max().year}-01-01', freq='YS'))
    ax.xaxis.set_major_formatter(mdates.DateFormatter('%Y'))
    ax.set_xlabel('Auction date')


def offering_history(p):
    fig, ax = plt.subplots(figsize=(7.4, 3.25), layout='constrained')
    for term, color in [(13, ORANGE), (26, BLUE)]:
        ax.step(p.auction_date, p[f'offering_usd_{term}w']/1e9, where='post',
                color=color, linewidth=1.45, label=f'{term}-week')
    ax.set_ylabel('Announced offering (USD billions)')
    date_axis(ax, p.auction_date)
    ax.legend(loc='upper left', frameon=False, ncols=2)
    style(ax)
    save(fig, 'figure1_offering_history')


def plot_distribution(gap):
    # Integer cents prevent boundary errors; count ties separately.
    fig, ax = plt.subplots(figsize=(7.4, 3.25), layout='constrained')
    limit = int(np.ceil(gap.abs().max()/10)*10)
    ends = np.arange(10, limit+1, 10)
    total = 0
    for sign, color in [(-1, BLUE), (1, ORANGE)]:
        magnitude = sign*gap
        counts = [int(magnitude.between(e-9,e).sum()) for e in ends]
        ax.bar(sign*(ends-5), counts, width=9.4, color=color, zorder=3)
        total += sum(counts)
    ties = int(gap.eq(0).sum())
    assert total + ties == len(gap)
    ax.axvline(0, color='#68757d', linewidth=1)
    ax.scatter([0],[ties], marker='D', s=32, color=INK, zorder=5, label=f'Ties ({ties})')
    median = gap.median()
    ax.axvline(median, color=INK, linestyle='--', linewidth=1.25, zorder=4, label=f'Median ({median:g}¢)')
    ax.text(.02,.96,'26-week higher', transform=ax.transAxes, color=BLUE, va='top', weight='medium')
    ax.text(.98,.96,'13-week higher', transform=ax.transAxes, color=ORANGE, va='top', ha='right', weight='medium')
    ax.set(xlabel='Coverage gap (13-week minus 26-week, cents per dollar accepted)', ylabel='Auction dates', xlim=(-limit-3,limit+3))
    ax.set_xticks(np.arange(-limit,limit+1,20))
    ax.set_ylim(0, ax.get_ylim()[1]*1.28)
    ax.legend(loc='upper right', bbox_to_anchor=(.99,.85), frameon=False, fontsize=9)
    style(ax)
    save(fig, 'figure2_gap_distribution')


def gap_history(p, gap):
    fig, ax = plt.subplots(figsize=(7.4, 3.35), layout='constrained')
    rolling = gap.rolling(13, min_periods=13).median()
    for positive, color, label in [(False, BLUE, '26-week higher'),(True, ORANGE,'13-week higher')]:
        mask = gap.gt(0) if positive else gap.lt(0)
        ax.scatter(p.auction_date[mask], gap[mask], s=10, color=color, alpha=.55, linewidths=0, label=label)
    ties = gap.eq(0)
    ax.scatter(p.auction_date[ties], gap[ties], s=13, color='#68757d', marker='D', linewidths=0, label='Tie')
    ax.axhline(0, color='#68757d', linewidth=.9)
    ax.plot(p.auction_date, rolling, color=INK, linewidth=1.8, label='Trailing 13-auction median')
    ax.set_ylabel('Coverage gap (cents)')
    date_axis(ax,p.auction_date)
    # Derive limits from the observed gaps, avoiding clipped data.
    ax.set_ylim(gap.min() - 8, gap.max() + 8)
    ax.legend(loc='upper center', bbox_to_anchor=(.5,1.20), frameon=False, ncols=2, fontsize=9)
    style(ax)
    save(fig, 'figure3_gap_history')


def main():
    pairs = pd.read_csv("data/derived/paired_auctions.csv", parse_dates=["auction_date"])
    TABLES.mkdir(parents=True, exist_ok=True)
    FIGURES.mkdir(parents=True, exist_ok=True)
    auction_characteristics(pairs).to_csv(TABLES / "table2_characteristics.csv",
                                          index=False, float_format="%.6f")

    summary = summarize_pairs(pairs)
    pd.DataFrame([summary]).to_csv("data/derived/paired_summary.csv", index=False, float_format="%.9f")
    annual = [compare_dates(year, group[GAP])
              for year, group in pairs.groupby(pairs["auction_date"].dt.year)]
    overall = compare_dates("All dates", pairs[GAP])
    assert sum(row["dates"] for row in annual) == overall["dates"]
    pd.DataFrame([overall, *annual]).to_csv(TABLES / "table3_paired_gaps.csv",
                                            index=False, float_format="%.6f")
    compare_auction_conditions(pairs, overall).to_csv(
        TABLES / "table4_auction_conditions.csv", index=False, float_format="%.6f"
    )
    # Export the sample construction as a paper exhibit, not a manually typed table.
    flow = pd.read_csv("data/derived/sample_counts.csv")
    remaining = flow["count"].tolist()
    # The first five rows are auctions; the last row is paired dates.
    flow["excluded"] = ([0] + [before - after for before, after in zip(remaining[:4], remaining[1:5])]
                        + [remaining[4] - 2 * remaining[5]])
    flow.to_csv(TABLES / "table1_sample_flow.csv", index=False)
    # The unit changes from auctions to pairs in the final row, so its exclusion
    # count is eligible auctions minus twice the number of matched dates.
    assert flow.excluded.iloc[-1] == 0
    pairs = pairs.sort_values("auction_date")
    gap_cents = (pairs[GAP] * 100).round().astype(int)
    with matplotlib.rc_context({"font.family": "DejaVu Sans", "font.size": 10,
                                "axes.labelcolor": INK, "text.color": INK,
                                "svg.fonttype": "path"}):
        offering_history(pairs)
        plot_distribution(gap_cents)
        gap_history(pairs, gap_cents)


if __name__ == "__main__":
    main()
