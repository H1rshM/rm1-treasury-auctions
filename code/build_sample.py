"""Build one row per paired Treasury bill auction date. Run from the repository root."""

from hashlib import sha256
from pathlib import Path

import pandas as pd


RAW = Path("data/raw/treasury_auctions_2026-11-24.csv")
DERIVED = Path("data/derived")
TERMS = ["13-Week", "26-Week"]
AMOUNTS = [
    "Total Accepted", "Total Tendered", "SOMA Accepted", "SOMA Tendered",
    "Competitive Accepted", "Competitive Tendered", "Noncompetitive Accepted",
    "FIMA Noncompetitive Accepted", "FIMA Noncompetitive Tendered",
]


def build_sample():
    expected_hash = "6e47db4d187ea181de02fbd057f05dc2895172e1b11fbec963aa9791aa576de0"
    assert sha256(RAW.read_bytes()).hexdigest() == expected_hash, "The frozen Treasury export has changed"
    data = pd.read_csv(RAW, dtype="string")
    assert data.shape == (11154, 114), "Unexpected size of the frozen Treasury export"
    dates = pd.to_datetime(data["Auction Date"], format="%Y-%m-%d", errors="raise")
    assert dates.notna().all(), "A missing auction date could hide an in-scope record"

    period = data.loc[dates.between("2019-01-01", "2025-12-31")]
    keys = ["CUSIP", "Issue Date"]
    assert period[keys + ["Security Type"]].notna().all().all()
    assert not period.duplicated(keys).any(), "Duplicate security and issue date"
    bills = period.loc[period["Security Type"] == "Bill"]
    assert bills["Cash Management Bill (CMB)"].isin(["Yes", "No"]).all()
    regular = bills.loc[bills["Cash Management Bill (CMB)"] == "No"]
    assert regular[["Security Term", "Security Term Week Year"]].notna().all().all()

    # The advertised week term includes reopenings and holidays that shift the day count.
    selected = regular["Security Term"].isin(TERMS)
    assert selected.equals(regular["Security Term Week Year"].isin(TERMS))
    auctions = regular.loc[selected].copy()
    assert auctions["Security Term"].equals(auctions["Security Term Week Year"])
    assert not auctions.duplicated(["Auction Date", "Security Term"]).any()

    issue = pd.to_datetime(auctions["Issue Date"], format="%Y-%m-%d", errors="raise")
    maturity = pd.to_datetime(auctions["Maturity Date"], format="%Y-%m-%d", errors="raise")
    auctions["term_days"] = (maturity - issue).dt.days
    assert auctions["term_days"].gt(0).all(), "Check issue and maturity dates"

    # Treasury's bid-to-cover subtotal excludes the Federal Reserve's SOMA on BOTH sides.
    for column in AMOUNTS:
        auctions[column] = pd.to_numeric(auctions[column], errors="raise")
        assert auctions[column].notna().all() and auctions[column].ge(0).all()
    auctions["bid_to_cover"] = pd.to_numeric(auctions["Bid To Cover Ratio"], errors="raise")
    assert auctions["bid_to_cover"].notna().all()
    auctions["accepted_usd"] = auctions["Total Accepted"] - auctions["SOMA Accepted"]
    auctions["tendered_usd"] = auctions["Total Tendered"] - auctions["SOMA Tendered"]
    # Build the same press-release subtotals from their individual components.
    # Ordinary noncompetitive bids are accepted in full. FIMA is reported separately.
    noncompetitive = auctions["Noncompetitive Accepted"]
    accepted_parts = auctions["Competitive Accepted"] + noncompetitive + auctions["FIMA Noncompetitive Accepted"]
    tendered_parts = auctions["Competitive Tendered"] + noncompetitive + auctions["FIMA Noncompetitive Tendered"]
    assert accepted_parts.eq(auctions["accepted_usd"]).all(), "Accepted subtotal differs from its components"
    assert tendered_parts.eq(auctions["tendered_usd"]).all(), "Tendered subtotal differs from its components"
    assert auctions["accepted_usd"].gt(0).all()
    assert auctions["tendered_usd"].ge(auctions["accepted_usd"]).all()
    rebuilt = auctions["tendered_usd"] / auctions["accepted_usd"]
    matches = rebuilt.round(2).eq(auctions["bid_to_cover"])
    assert matches.all(), auctions.loc[~matches, ["Auction Date", "CUSIP", "Bid To Cover Ratio"]]

    # Use announced amounts to compare the planned sales, before any bids were placed.
    auctions["offering_usd"] = pd.to_numeric(auctions["Offering Amount"], errors="raise")
    assert auctions["offering_usd"].gt(0).fillna(False).all(), "Missing or nonpositive offering amount"
    auctions["competitive_close_et"] = pd.to_datetime(
        auctions["Closing Time (ET) - Competitive"], format="%I:%M %p", errors="raise"
    ).dt.strftime("%H:%M")
    assert auctions["competitive_close_et"].notna().all(), "Missing competitive bidding deadline"
    assert auctions["Reopening"].isin(["Yes", "No"]).all(), "Missing or invalid reopening status"
    auctions["reopening"] = auctions["Reopening"]

    # An outer join makes dates with only one maturity visible before forming pairs.
    columns = [
        "Auction Date", "CUSIP", "term_days", "accepted_usd", "tendered_usd", "bid_to_cover",
        "offering_usd", "competitive_close_et", "reopening",
    ]
    short = auctions.loc[auctions["Security Term"] == "13-Week", columns]
    long = auctions.loc[auctions["Security Term"] == "26-Week", columns]
    joined = short.merge(long, on="Auction Date", how="outer", validate="one_to_one",
                         suffixes=("_13w", "_26w"), indicator=True)
    unmatched = joined.loc[joined["_merge"] != "both", ["Auction Date", "_merge"]]
    assert unmatched.empty, f"Investigate unmatched dates before excluding any:\n{unmatched}"
    paired = joined.drop(columns="_merge").rename(columns={
        "Auction Date": "auction_date", "CUSIP_13w": "cusip_13w", "CUSIP_26w": "cusip_26w"
    }).sort_values("auction_date")
    assert 2 * len(paired) == len(auctions)

    # The first regular sale of the week beginning 31 Dec 2018 falls outside the study.
    # Check consecutive calendar weeks, allowing auctions to move away from Monday.
    weeks = pd.to_datetime(paired["auction_date"]).dt.to_period("W-SUN")
    expected = pd.period_range("2019-01-07", "2025-12-29", freq="W-SUN")
    assert pd.PeriodIndex(weeks).equals(expected), "Investigate a missing or repeated auction week"
    paired["coverage_gap_13w_minus_26w"] = (paired["bid_to_cover_13w"] - paired["bid_to_cover_26w"]).round(2)

    counts = pd.Series({
        "Raw auction records": len(data),
        "Auction records dated 2019–2025": len(period),
        "Bill records": len(bills),
        "Regular bill records": len(regular),
        "Regular 13-week and 26-week records": len(auctions),
        "Distinct matched auction dates": len(paired),
    }, name="count").rename_axis("sample_step")

    DERIVED.mkdir(parents=True, exist_ok=True)
    paired.to_csv(DERIVED / "paired_auctions.csv", index=False, float_format="%.2f")
    counts.to_csv(DERIVED / "sample_counts.csv")
    print(counts.to_string())


if __name__ == "__main__":
    build_sample()
