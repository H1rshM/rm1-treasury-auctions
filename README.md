# Bidding in U.S. Treasury bill auctions

## Overview

When 13-week and 26-week Treasury bills were auctioned on the same day from 2019 through 2025, which maturity typically received more bids per dollar accepted, and by how much? This BEEM136 practice project uses the Treasury's published bid-to-cover ratios and gives each paired auction date equal weight.

## Requirements

Python 3.12.14 and pandas 2.2.3 were used for sample construction. From the repository root, install the listed package with `python -m pip install -r requirements.txt`. No proprietary software, credentials, or network access are needed to run the cleaning step once dependencies are installed.

## Data

The primary source is the U.S. Treasury Bureau of the Fiscal Service, [Treasury Securities Auctions Data](https://fiscaldata.treasury.gov/datasets/treasury-securities-auctions-data/treasury-securities-auctions-data/). On 24 November 2026, the historical table was exported using **All** dates, **Select Columns → Select All**, and **Download CSV File**. The unchanged 11,154-row, 114-field export is `data/raw/treasury_auctions_2026-11-24.csv`. The historical table's record dates span 15 November 1979 to 30 October 2026. The study period is defined by **Auction Date**, inclusive of 1 January 2019 and 31 December 2025. Treasury [permits redistribution](https://fiscaldata.treasury.gov/api-documentation/#license-and-authorization).

SHA-256 of the original file: `6e47db4d187ea181de02fbd057f05dc2895172e1b11fbec963aa9791aa576de0`.

## How to run

From the repository root, run `python run_all.py`. At this stage it rebuilds the two derived CSVs listed below. The raw file is included. Sample construction took about one second on the development machine.

## Output map

| File | Producing script | Contents |
|---|---|---|
| `data/derived/sample_counts.csv` | `code/build_sample.py` | Record counts after each restriction, then the number of paired dates. |
| `data/derived/paired_auctions.csv` | `code/build_sample.py` | One row per auction date, with CUSIP, dollar amounts and coverage for each maturity, and the 13-week minus 26-week coverage gap. |

The `13w` and `26w` suffixes denote the maturity **as auctioned**. Tendered and accepted amounts are nominal U.S. dollars excluding the Federal Reserve's System Open Market Account (SOMA). Coverage is dollars bid per dollar accepted, at Treasury's published two-decimal precision. A zero gap is a tie at that precision. Paper exhibits will be added during analysis.
