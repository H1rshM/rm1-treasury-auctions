# Bidding in U.S. Treasury bill auctions

## Overview

When the U.S. Treasury sold 13-week and 26-week bills on the same day, which bill attracted more bids for each dollar Treasury accepted? The study compares 365 pairs of auctions held from 2019 to 2025. The 26-week bill received more bids per dollar accepted on 245 dates (67.1%). The 13-week bill drew more dollars in bids on average, but Treasury also sold more of it.

## Requirements

The revised project was tested end to end in GitHub Codespaces (Ubuntu Linux, Python 3.12.3) on 13 December 2026, using all 14 pinned dependencies, including Typst 0.14.9. The setup command below installs all the packages, including the compiler for the paper. Once they are installed, the project runs offline. The exact versions are in [requirements.txt](requirements.txt).

## Data

The original Treasury export is in `data/raw/treasury_auctions_2026-11-24.csv`. It contains 11,154 records and 114 fields. The file contains all dates and columns from the historical table as downloaded on 24 November 2026. Before reading the file, the cleaning script checks that it matches the original download. [Treasury Securities Auctions Data](https://fiscaldata.treasury.gov/datasets/treasury-securities-auctions-data/treasury-securities-auctions-data/) · [Treasury data-use terms](https://fiscaldata.treasury.gov/api-documentation/#license-and-authorization)

One row in the source describes an auction. A bill can be sold again under the same security identifier (CUSIP), so the script uses the CUSIP and issue date together to check for duplicates. It selects regular 13-week and 26-week bills by their advertised term and pairs them by auction date. The sample covers January 2019 through December 2025.

In the paired data, `13w` and `26w` identify the two maturities. Bid and award amounts are in U.S. dollars and exclude Federal Reserve rollovers through the System Open Market Account (SOMA). Bid-to-cover is the amount bid divided by the amount accepted. The coverage gap is the 13-week ratio minus the 26-week ratio. A negative gap means the 26-week bill had higher coverage. Treasury publishes the ratios to two decimal places, so a reported tie can hide a small difference.

The paired data also record Treasury’s announced offering size in U.S. dollars, the competitive bidding deadline in Eastern Time, and whether each sale reopened an existing security. Table 4 uses these fields to compare the coverage gap within subsets of auction dates.

## How to run

Open a terminal in the folder containing `run_all.py`. Use Python 3.12 (not the default Python 3.14 in some Codespaces images). On Ubuntu, if virtual environment creation reports that `ensurepip` is unavailable, install the missing package with `sudo apt-get update && sudo apt-get install -y python3.12-venv`. Create a virtual environment using Python 3.12:

```sh
python3.12 -m venv .venv
```

On Windows, use `py -3.12 -m venv .venv` instead. Activate it with `source .venv/bin/activate` on Linux or macOS, or `.\.venv\Scripts\Activate.ps1` in Windows PowerShell. Check that `python --version` reports Python 3.12 before installing the packages.

```sh
python -m pip install -r requirements.txt
python -m pip check
```

Run this command whenever you want to rebuild the project.

```sh
python run_all.py
```

The command reads the included raw CSV and rebuilds the derived data, all four tables, all three figures and `paper/paper.pdf`. The complete revised analytical and PDF compilation pipeline took 2.4 seconds in the Codespaces test, excluding installation. Runtime varies by machine. Allow one minute for the replication command.

## Output map

| Exhibit in the paper | Script | Output file |
|---|---|---|
| Table 1. Sample construction | `code/analyze_auctions.py` | `output/tables/table1_sample_flow.csv` |
| Table 2. Size and coverage of individual auctions | `code/analyze_auctions.py` | `output/tables/table2_characteristics.csv` |
| Table 3. Within-date coverage gaps and frequency of higher coverage | `code/analyze_auctions.py` | `output/tables/table3_paired_gaps.csv` |
| Table 4. Coverage gaps by auction condition | `code/analyze_auctions.py` | `output/tables/table4_auction_conditions.csv` |
| Figure 1. Announced offering amounts over time | `code/analyze_auctions.py` | `output/figures/figure1_offering_history.svg` |
| Figure 2. Distribution of same-day coverage gaps | `code/analyze_auctions.py` | `output/figures/figure2_gap_distribution.svg` |
| Figure 3. Weekly coverage gaps over time | `code/analyze_auctions.py` | `output/figures/figure3_gap_history.svg` |

To trace a result, start with `data/derived/paired_auctions.csv`. Each row contains the two auctions on one date, their bid and award amounts, their coverage ratios and the gap. The cleaning script, `code/build_sample.py`, creates that file and records how many observations remain after each step in `data/derived/sample_counts.csv`. It checks the dollar amounts against their components and reconstructs Treasury’s published ratio for every auction in the sample.

The analysis script saves further results quoted in the paper, including the rounding check, in `data/derived/paired_summary.csv`. The editable paper, `paper/paper.typ`, reads the results directly from the generated files.

## Use of AI tools

ChatGPT was used for coding suggestions and assistance with implementing and revising code and preparing the replication package, grammar and wording checks, and reviewing the consistency and plausibility of results.
