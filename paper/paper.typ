// All empirical quantities in the text and exhibits come from the replication outputs.
#let chars = csv("../output/tables/table2_characteristics.csv", row-type: dictionary)
#let results = csv("../output/tables/table3_paired_gaps.csv", row-type: dictionary)
#let conditions = csv("../output/tables/table4_auction_conditions.csv", row-type: dictionary)
#let equal-offering = conditions.find(r => r.comparison == "Same announced offering size")
#let flow = csv("../output/tables/table1_sample_flow.csv", row-type: dictionary)
#let pairs = csv("../data/derived/paired_auctions.csv", row-type: dictionary)
#let all = results.first()
#let year(y) = results.find(r => r.period == y)
#let measure(w, m) = chars.find(r => r.weeks == w and r.measure == m)
#let example = pairs.find(r => r.auction_date == "2024-04-01")
#let cents = int(calc.round(calc.abs(float(all.median_gap)) * 100))
#let paired-summary = csv("../data/derived/paired_summary.csv", row-type: dictionary).first()

// Preserve trailing zeros and show a true minus sign in tables.
#let fixed(v, digits) = {
  let x = float(v)
  let scale = calc.pow(10, digits)
  let n = int(calc.round(calc.abs(x) * scale))
  let decimals = str(calc.rem(n, scale))
  (if x < 0 { "−" } else { "" }) + str(calc.quo(n, scale)) + "." + "0" * (digits - decimals.len()) + decimals
}
#let pct(v) = fixed(v, 1) + "%"
#let dollars(b) = "$" + fixed(b, 1)
#let thousands(s) = if s.len() > 3 { s.slice(0, -3) + "," + s.slice(-3) } else { s }
#let ink = rgb("#202c36")
#let navy = rgb("#234d64")
#let rule = rgb("#bac8ce")
#let author = "Harsh Mehrotra"
#set document(title: "Bidding in U.S. Treasury bill auctions", author: author, date: none)
#set page(paper: "a4", margin: (left: 25mm, right: 24mm, top: 21mm, bottom: 20mm),
  footer: context align(right, text(9pt, fill: navy, str(counter(page).get().first()))))
#set text(font: "Libertinus Serif", size: 11.5pt, fill: ink, lang: "en")
#set par(justify: false, leading: 0.72em, spacing: 0.75em)
#set heading(numbering: none)
#show heading.where(level: 1): it => block(above: 10pt, below: 5pt,
   text(size: 18pt, weight: "bold", fill: navy, it.body))
#show heading.where(level: 2): it => block(above: 7pt, below: 3pt,
   text(size: 13pt, weight: "bold", fill: navy, it.body))
#let caption(kind, body) = block(above: 6pt, below: 4pt)[#text(11.5pt, weight: "bold")[#kind. #body]]
#let note(body) = block(above: 3pt, below: 6pt, text(size: 9.7pt, body))

#text(26pt, weight: "bold")[Bidding in U.S. Treasury bill auctions]
#linebreak()
#text(16pt, fill: navy)[A same-day comparison of 13- and 26-week bills, 2019–2025]
#linebreak()
#text(12pt, weight: "medium", author)
#v(4pt)
#line(length: 100%, stroke: 0.7pt + rule)

= Introduction
When the U.S. Treasury sells 13-week and 26-week bills on the same day, which bill attracts more dollars in bids for each dollar Treasury accepts? A larger sale can attract more dollars in bids simply because more debt is available. The bid-to-cover ratio puts those bids in relation to the amount sold.

Greenwood, Hanson and Stein (2015) explain why the maturity of government debt matters. Short-term debt gives investors a safe place to hold cash, while issuing it requires the government to refinance more often. The U.S. Government Accountability Office (2026, pp. 31–33) compares coverage across broad classes of Treasury securities using moving averages weighted by offering size. Here, we compare two bill maturities on the same calendar date, and each date counts equally.

The analysis also compares bidding and award amounts, and describes how coverage differs across auction conditions. It is a descriptive comparison, not an estimate of a causal maturity effect.

The 26-week bill had higher coverage on #all.higher_26w of #all.dates dates (#pct(all.higher_26w_pct)). At the median, it attracted #cents cents more in bids per dollar accepted. The 13-week bill, however, received more dollars in bids per auction on average.

= Data and sample
The source is a public administrative dataset rather than a sample of individual investors. I use the historical export accessed on 24 November 2026, keeping the original CSV unchanged. The cleaning script checks its SHA-256 checksum and expected dimensions before processing the data. The study period is defined by auction date rather than the issue date; the unit of analysis is a pair of auctions, one of each advertised maturity, conducted on the same date.

The Bureau of the Fiscal Service’s historical _Treasury Securities Auctions Data_ file contains #thousands(flow.at(0).count) records. Each row describes one auction, including sales that reopen an existing security. Of the #thousands(flow.at(1).count) auction records dated January 2019 through December 2025, #thousands(flow.at(2).count) are bills. Excluding cash-management bills leaves #thousands(flow.at(3).count) regular bills. All #flow.at(4).count eligible 13- and 26-week auctions matched with the other maturity on the same date, yielding #flow.at(5).count pairs.

#block(breakable: false)[
#caption("Table 1", [Sample construction])
#table(columns: (3.1fr, 0.9fr, 0.9fr), align: (left, right, right), inset: (x: 5pt, y: 4pt), stroke: none,
  table.hline(stroke: 0.8pt + navy),
  table.header([*Step*], [*Retained*], [*Excluded*]),
  table.hline(stroke: 0.45pt + rule),
  ..flow.map(r => (r.sample_step, thousands(r.count), thousands(r.excluded))).flatten(),
  table.hline(stroke: 0.8pt + navy))
#note([Source: U.S. Treasury historical export. The first five rows count individual auctions. The last row counts matched dates, and the final exclusion count is the number of eligible auctions without a partner.])
]

== Identifying comparable sales
Treasury can sell a bill again under the same security identifier (CUSIP). The duplicate check therefore uses both the CUSIP and the issue date. There are #paired-summary.distinct_cusips distinct CUSIPs in the selected records, of which #paired-summary.shared_cusips appear at both maturities. Removing repeated CUSIPs alone would therefore discard valid auctions. A second check confirms that each date has just one auction of each selected term. Pairing the auctions by their actual sale date gives one pair in every week from 7 January 2019 to 29 December 2025, including weeks when the sale moved to Tuesday.

The advertised term can differ slightly from the number of days between issue and maturity. Treasury advertised the 1 April 2024 sale of CUSIP #example.cusip_13w as a 13-week bill, although it matured #example.term_days_13w days after issue (Treasury, 2024a). Requiring exactly 91 or 182 days would drop #paired-summary.excluded_by_exact_days eligible auctions. The two fields that Treasury uses to report the term agree for every selected sale.

The cleaning script parses the relevant dates, checks that monetary values are nonnegative and verifies that the required fields are present. It splits the selected records by maturity and performs a one-to-one outer join on auction date. This exposes any date that has only one maturity, rather than silently dropping it through an inner join. The merge indicator confirms that all eligible auctions have a partner; the resulting file has one row per matched date. A final check verifies that consecutive calendar weeks are represented, even when a holiday shifts the actual auction date.

== Auction characteristics
The announced offering amount is the planned amount of debt to be sold, recorded before bids are submitted. The accepted amount is the award subtotal used in the coverage calculation; the two are close but not identical. Amounts are reported in nominal U.S. dollars. The competitive bidding deadline is recorded in Eastern Time and reopening status indicates a further sale of an existing security.

#block(breakable: false)[
#caption("Figure 1", [Announced offering amounts over time])
#align(center, image("../output/figures/figure1_offering_history.svg", width: 88%, alt: "Weekly announced offering sizes for both maturities from 2019 to 2025."))
#note([Source: U.S. Treasury, _Treasury Securities Auctions Data_, #all.dates matched dates, 2019–2025. Lines connect announced offering amounts as steps, in nominal USD billions.])
]

The 13-week offering was larger on #paired-summary.larger_short_offering dates and smaller on #paired-summary.larger_long_offering dates. The remaining dates have equal announced offerings. This systematic difference is relevant when interpreting the bid-to-cover ratio.


#block(breakable: false)[
#caption("Table 2", [Size and coverage of individual auctions])
#block(width: 100%)[
#set text(size: 10.6pt)
#table(columns: (0.85fr, 2.1fr, 0.85fr, 0.85fr, 0.85fr, 0.85fr), align: (left, left, right, right, right, right),
  inset: (x: 5pt, y: 3.2pt), stroke: none,
  table.hline(stroke: 0.8pt + navy),
  table.header([*Bill*], [*Measure*], [*Mean*], [*P25*], [*Median*], [*P75*]),
  table.hline(stroke: 0.45pt + rule),
  ..chars.map(r => {
    let d = if r.measure == "Bid-to-cover ratio" { 2 } else { 1 }
    let term = if r.measure.starts-with("Tendered") { r.weeks + "-week" } else { "" }
    (term, r.measure, fixed(r.mean, d), fixed(r.p25, d), fixed(r.median, d), fixed(r.p75, d))
  }).flatten(),
  table.hline(y: 4, stroke: 0.4pt + rule), table.hline(stroke: 0.8pt + navy))
]
#note([Each maturity has #all.dates auctions. Dollar amounts are billions of nominal U.S. dollars. P25 and P75 are the 25th and 75th percentiles across dates, with linear interpolation. Amounts exclude the Federal Reserve’s System Open Market Account (SOMA).])
]

The table describes the distribution of individual-auction outcomes for each maturity before comparing them within dates. The 13-week auctions are larger in both average bids and awards, but the 26-week auctions have higher mean and median coverage. These marginal summaries alone do not show how often one maturity has higher coverage on the same date; the matched comparison below answers that question.

= Methods
Bid-to-cover is the dollar value of bids submitted divided by the dollar value accepted. Let $T_(m,t)$ and $A_(m,t)$ denote total tendered and accepted amounts, and $S_(m,t)^T$ and $S_(m,t)^A$ the corresponding SOMA amounts. The coverage ratio is:

$ C_(m,t) = (T_(m,t) - S_(m,t)^T) / (A_(m,t) - S_(m,t)^A) $

Treasury’s subtotals include competitive bids, ordinary noncompetitive bids and noncompetitive bids from foreign and international monetary authorities. They exclude SOMA rollovers. On 1 April 2024, bidders offered #dollars(float(example.tendered_usd_13w) / 1e9) billion for the 13-week bill and Treasury accepted #dollars(float(example.accepted_usd_13w) / 1e9) billion. That gave a ratio of #example.bid_to_cover_13w, against #example.bid_to_cover_26w for the 26-week bill, and a same-day gap of #fixed(example.coverage_gap_13w_minus_26w, 2) (Treasury, 2024b, 2024c). The cleaning script checks both subtotals against their competitive, noncompetitive and FIMA components and verifies that the accepted subtotal is positive. Dividing the checked subtotals reproduces all #flow.at(4).count published ratios to two decimal places. The published ratios are used in the main analysis; the reconstructed unrounded ratios are used in a sensitivity check.

== Matched comparison
On auction date $t$, the gap is $G_t = C_(13,t) - C_(26,t)$, where $C$ is the published bid-to-cover ratio for the indicated maturity. A negative gap means the 26-week bill attracted more bids per dollar accepted. The mean and median are calculated after subtracting the two ratios on each date. With $N$ matched dates, the mean is $sum_(t=1)^N G_t / N$, and the share with higher 26-week coverage is $sum_(t=1)^N I(G_t < 0) / N$, where $I$ equals one when the condition holds and zero otherwise. The median is taken across the date-level gaps. These summaries give each date equal weight; they are not pooled coverage ratios or differences between marginal medians. Dates with equal published ratios count towards the denominator of each percentage. Repeating the comparison with ratios calculated from the dollar amounts shows how much rounding matters.

Pairing fixes the calendar date. The auctions can still differ in offering size, competitive bidding deadline or reopening status. We compare equal and unequal offering amounts, identical and different competitive deadlines, and dates with and without two reopenings. The groups overlap across characteristics but each characteristic and its complement partition the full sample. The intersection of equal offerings, identical deadlines and two reopenings is reported separately. These are descriptive subgroup comparisons, not controls in a causal design.


#block(breakable: false)[
= Results
#caption("Table 3", [Within-date coverage gaps and frequency of higher coverage])
#block(width: 100%)[
#set text(size: 10.2pt)
#table(columns: (0.95fr, 0.55fr, 0.78fr, 0.78fr, 1.26fr, 1.26fr, 1fr),
  align: (left, right, right, right, right, right, right), inset: (x: 4.5pt, y: 4.3pt), stroke: none,
  table.hline(stroke: 0.8pt + navy),
  table.header([*Period*], [*Dates*], [*Median*], [*Mean*], [*13-week higher*], [*26-week higher*], [*Tied*]),
  table.hline(stroke: 0.45pt + rule),
  ..results.map(r => {
    let countshare(count, share) = count + " (" + pct(share) + ")"
    (r.period, r.dates, fixed(r.median_gap, 3), fixed(r.mean_gap, 3),
     countshare(r.higher_13w, r.higher_13w_pct), countshare(r.higher_26w, r.higher_26w_pct), countshare(r.tie, r.tie_pct))
  }).flatten(),
  table.hline(y: 2, stroke: 0.45pt + rule), table.hline(stroke: 0.8pt + navy))
]
#note([Gaps are the 13-week ratio minus the 26-week ratio, in dollars bid per dollar accepted. The last three columns give dates and the percentage of the row total. Annual medians can fall halfway between two reported gaps. Percentages are rounded independently.])
]

The median gap was #fixed(all.median_gap, 2) and the mean was #fixed(all.mean_gap, 3). The 26-week bill had higher published coverage on #all.higher_26w dates, the 13-week bill on #all.higher_13w, and the two tied on #all.tie. Using the dollar amounts before rounding puts the 13-week bill slightly ahead on #paired-summary.published_ties_higher_13w_unrounded of those dates. The 26-week bill still leads on #paired-summary.higher_26w_unrounded dates, and the median gap is #fixed(paired-summary.median_gap_unrounded, 3).

Restricting both maturities to exactly 91 and 182 calendar days leaves #paired-summary.exact_pairs dates. The longer bill leads on #paired-summary.exact_higher_26w of those dates, and the median gap is #fixed(paired-summary.exact_median_gap, 2). The main finding is therefore not dependent on retaining auctions with a slightly different actual duration.

The shorter bill received #dollars(measure("13","Tendered (USD bn)").mean) billion in bids per auction on average, compared with #dollars(measure("26","Tendered (USD bn)").mean) billion for the longer bill (Table 2). Treasury also accepted more at the shorter maturity, averaging #dollars(measure("13","Accepted (USD bn)").mean) billion against #dollars(measure("26","Accepted (USD bn)").mean) billion. On #paired-summary.more_13w_bids_higher_26w_coverage of #all.dates dates (#pct(paired-summary.share_pct_more_13w_bids_higher_26w_coverage)), the 13-week bill attracted more dollars in bids yet had lower coverage. On those dates the difference in the amounts Treasury accepted was proportionally larger than the difference in bids.

#block(breakable: false)[
#caption("Figure 2", [Distribution of same-day coverage gaps])
#align(center, image("../output/figures/figure2_gap_distribution.svg", width: 96%, alt: "Histogram of paired gaps in cents, with median and ties marked."))
#note([Source: U.S. Treasury, #all.dates paired dates in 2019–2025. Bars count dates in ten-cent bins on either side of zero. The diamond marks the #all.tie ties; the dashed line marks the median. Negative gaps indicate higher 26-week coverage.])
]

The two bills were within ten cents per dollar of each other on #paired-summary.within_ten_cents dates, including ties. The middle half of the gaps ran from #fixed(paired-summary.p25_gap, 2) to #fixed(paired-summary.p75_gap, 2) dollars per dollar accepted. The distribution highlights considerable variation even though the median gap favours the longer bill.

== Variation over time
The median favoured the 26-week bill in every year, although the size of its advantage varied. In 2020 it had higher coverage on #year("2020").higher_26w of #year("2020").dates dates and the median gap was #fixed(year("2020").median_gap, 2). In 2023 the median gap narrowed to #fixed(year("2023").median_gap, 3).

#block(breakable: false)[
#caption("Figure 3", [Weekly coverage gaps over time])
#align(center, image("../output/figures/figure3_gap_history.svg", width: 96%, alt: "Weekly coverage gaps with a trailing 13-date median."))
#note([Source: U.S. Treasury, #all.dates paired dates, 2019–2025. Each point represents a date. The dark line is the median of the current and preceding 12 auction dates; it begins only when 13 dates are available. Negative values favour the 26-week bill.])
]

The time-series figure shows that coverage varies substantially within years as well as across them. The trailing median summarises short-run variation without assuming a fitted time trend or independent observations. It does not explain the causes of changes in coverage.

= Comparisons within the matched sample
#block(breakable: false)[
#caption("Table 4", [Coverage gaps by auction condition])
#block(width: 100%)[
#set text(size: 10.4pt)
#table(columns: (2.9fr, 0.55fr, 1.25fr, 0.95fr), align: (left, right, right, right),
  inset: (x: 5pt, y: 3.6pt), stroke: none,
  table.hline(stroke: 0.8pt + navy),
  table.header([*Comparison*], [*Dates*], [*26-week higher*], [*Median gap*]),
  table.hline(stroke: 0.45pt + rule),
  ..conditions.map(r => (
    r.comparison, r.dates, r.higher_26w + " (" + pct(r.higher_26w_pct) + ")", fixed(r.median_gap, 3)
  )).flatten(),
  table.hline(y: 2, stroke: 0.45pt + rule), table.hline(stroke: 0.8pt + navy))
]
#note([Gaps are 13-week minus 26-week coverage. Shares include ties. Each condition and its complement sum to the full sample; groups for different characteristics may overlap.])
]

The median 26-week lead fell from #cents cents per dollar accepted in the full sample to #fixed(calc.abs(float(equal-offering.median_gap)) * 100, 1) cents on the #equal-offering.dates dates with equal announced offerings. Those dates occur only in #paired-summary.equal_offering_years. Equal offerings do not imply identical awards, and the mix of years and other auction features differs across groups. The smaller median gap cannot be attributed to offering size alone.

The 13-week bill was a reopening on #paired-summary.short_reopenings dates, while the 26-week bill was a reopening on #paired-summary.long_reopenings dates. The reopening comparison therefore describes the 26-week bill’s status rather than a symmetric effect of reopening. The same-deadline comparison removes observed differences in closing times, not all differences in conditions within the day. The intersection has only #conditions.last().dates dates, so its results should be treated as exploratory.

= Conclusion
Across the matched dates, the 26-week bill usually attracted more bids per dollar accepted. The 13-week bill drew more dollars in bids on average and Treasury also accepted more at that maturity. The subgroup comparisons indicate that the magnitude of this advantage varies across auction conditions, but they do not isolate the effect of any one characteristic. The results leave open whether investors preferred the longer maturity or whether differences in the amounts offered and the rates bid explain the gap. Coverage alone cannot tell us how many investors bid or which maturity was cheaper for Treasury to issue.

The sample includes every eligible auction date in the period. The statistics describe those dates, so the analysis reports no sampling standard errors or significance tests. Successive weeks can share market conditions, and a security may appear at both maturities in different weeks. The data do not identify individual bidders or their demand curves; matching dates does not eliminate all other differences between auctions. To study borrowing costs, a further comparison would need the auction rate and a market benchmark for each maturity on the same date.

== Replication
The raw export, cleaning and analysis scripts, generated tables and figures, and editable paper source are organised separately. The single entry point runs the cleaning and analysis scripts in order and compiles the paper. The tables and numerical quantities are read from the generated CSV files rather than transcribed. The README maps each exhibit to its output and records the software requirements.

== References
#set text(size: 9.8pt)
#set par(spacing: 0.42em)
Greenwood, R., S. G. Hanson and J. C. Stein (2015). #link("https://ideas.repec.org/a/bla/jfinan/v70y2015i4p1683-1722.html")[A comparative-advantage approach to government debt maturity]. _Journal of Finance_ 70(4), 1683–1722.

U.S. Government Accountability Office (2026). #link("https://www.gao.gov/assets/gao-26-107529.pdf")[_Federal Debt Management: Treasury Is Meeting Borrowing Needs but the Deteriorating Fiscal Outlook Poses Risks_]. GAO-26-107529, March.

U.S. Treasury, Bureau of the Fiscal Service. #link("https://fiscaldata.treasury.gov/datasets/treasury-securities-auctions-data/treasury-securities-auctions-data/")[_Treasury Securities Auctions Data_], historical table. Accessed 24 November 2026.

U.S. Treasury (2024a–c). #link("https://www.treasurydirect.gov/instit/annceresult/press/preanre/2024/A_20240328_1.pdf")[13-week offering announcement], 28 March. Auction results for #link("https://www.treasurydirect.gov/instit/annceresult/press/preanre/2024/R_20240401_2.pdf")[the 13-week bill] and #link("https://www.treasurydirect.gov/instit/annceresult/press/preanre/2024/R_20240401_1.pdf")[the 26-week bill], 1 April.
