# Bidding in U.S. Treasury bill auctions

## Overview

When 13-week and 26-week Treasury bills were auctioned on the same day in 2019–2025, which maturity received more bids per dollar accepted? This practice project pairs 365 regular sales of each maturity by auction date. It measures the median within-date coverage gap and the shares of dates favouring each maturity, overall and by calendar year.

## Requirements

Python 3.12.14, tested on Linux. The complete package versions are in [requirements.txt](requirements.txt). pandas constructs the sample and summaries, NumPy and Matplotlib produce the figure, and the Typst Python package compiles the editable paper with bundled fonts. The analysis is deterministic. No credentials, proprietary software, separate typesetting installation or research-data download are required.

## Data

The Bureau of the Fiscal Service publishes the [Treasury Securities Auctions Data](https://fiscaldata.treasury.gov/datasets/treasury-securities-auctions-data/treasury-securities-auctions-data/). On 24 November 2026 the historical table was exported using **All** dates, **Select Columns → Select All**, then **Download CSV File**. The original file is included at `data/raw/treasury_auctions_2026-11-24.csv`. It contains 11,154 records and 114 fields. Its record dates span 15 November 1979 to 30 October 2026. The sample uses **Auction Date**. The script checks the original file’s SHA-256 against `6e47db4d187ea181de02fbd057f05dc2895172e1b11fbec963aa9791aa576de0`. See the [Treasury data-use terms](https://fiscaldata.treasury.gov/api-documentation/#license-and-authorization).

Each issuance or reopening has a CUSIP and an issue date. Regular bill status and the advertised term identify in-scope auctions. The analytical data have one row per paired auction date. The suffixes `13w` and `26w` identify maturities as auctioned. The paired file retains the CUSIPs, actual days from issue to maturity, amounts tendered and accepted in nominal U.S. dollars excluding the System Open Market Account (SOMA), and Treasury’s published coverage ratios. The gap is the 13-week ratio minus the 26-week ratio. A tie means equal ratios at published precision. There is no imputation.

## How to run

Open a terminal at the repository root. With Python 3.12 active, install the requirements once using `python -m pip install -r requirements.txt`. For isolation on Linux or macOS, first create an environment with `python -m venv .venv` and activate it with `source .venv/bin/activate`. On Windows PowerShell the activation command is `.\.venv\Scripts\Activate.ps1`.

Run this single command from the root:

```sh
python run_all.py
```

The full rebuild takes approximately 2 seconds (0.03 minutes) on the tested Linux machine, excluding package installation. It recreates the three derived CSVs, both tables, the figure and `paper/paper.pdf`. The raw CSV is the sole data input. After dependency installation the rebuild can run offline.

## Output map

| Paper exhibit | Generating script | Output file |
|---|---|---|
| Table 1. Size and coverage of individual auctions | `code/analyze_auctions.py` | `output/tables/table1_characteristics.csv` |
| Table 2. Within-date coverage gaps and frequency of higher coverage | `code/analyze_auctions.py` | `output/tables/table2_paired_gaps.csv` |
| Figure 1. Distribution of same-day coverage gaps | `code/analyze_auctions.py` | `output/figures/figure1_gap_distribution.svg` |

`code/build_sample.py` creates `data/derived/sample_counts.csv` and `data/derived/paired_auctions.csv`. It verifies one-to-one date matching, successive auction weeks, valid amounts and agreement between the reconstructed subtotals and Treasury’s published ratios. Each run also checks both dollar subtotals against their competitive, ordinary noncompetitive and foreign monetary authority components for all 730 auctions. `code/analyze_auctions.py` writes `data/derived/paired_summary.csv` for the text, including the number of dates with more dollars bid on the 13-week bill and higher coverage on the 26-week bill, and the comparison before rounding. The editable source `paper/paper.typ` reads the generated data, tables and figure directly. It formats the numbers in the text and exhibits at the precision shown.
