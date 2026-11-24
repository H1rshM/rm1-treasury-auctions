# Bidding in U.S. Treasury bill auctions

## Overview

When 13-week and 26-week Treasury bills were auctioned on the same day from 2019 through 2025, which maturity typically received more bids per dollar accepted, and by how much? This BEEM136 practice project uses the Treasury's published bid-to-cover ratios and gives each paired auction date equal weight.

## Requirements

Python is the project language. Software versions and run instructions will reflect the workflow executed at each stage.

## Data

The primary source is the U.S. Treasury Bureau of the Fiscal Service, [Treasury Securities Auctions Data](https://fiscaldata.treasury.gov/datasets/treasury-securities-auctions-data/treasury-securities-auctions-data/). On 24 November 2026, the historical table was exported using **All** dates, **Select Columns → Select All**, and **Download CSV File**. The unchanged 11,154-row, 114-field export is `data/raw/treasury_auctions_2026-11-24.csv`. The historical table's record dates span 15 November 1979 to 30 October 2026. The study period is defined by **Auction Date**, inclusive of 1 January 2019 and 31 December 2025. Treasury [permits redistribution](https://fiscaldata.treasury.gov/api-documentation/#license-and-authorization).

SHA-256 of the original file: `6e47db4d187ea181de02fbd057f05dc2895172e1b11fbec963aa9791aa576de0`.

## How to run

The replication workflow is under development.

## Output map

Paper exhibits are scheduled for the analysis stage.
