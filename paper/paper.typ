// All empirical quantities in the text and exhibits come from the replication outputs.
#let chars = csv("../output/tables/table1_characteristics.csv", row-type: dictionary)
#let results = csv("../output/tables/table2_paired_gaps.csv", row-type: dictionary)
#let flow = csv("../data/derived/sample_counts.csv", row-type: dictionary)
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
#set document(title: "Bidding in U.S. Treasury bill auctions", date: none)
#set page(paper: "a4", margin: (left: 25mm, right: 24mm, top: 21mm, bottom: 20mm),
  footer: context align(right, text(9pt, fill: navy, str(counter(page).get().first()))))
#set text(font: "Libertinus Serif", size: 11.1pt, fill: ink, lang: "en")
#set par(justify: false, leading: 0.66em, spacing: 0.68em)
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
#v(4pt)
#line(length: 100%, stroke: 0.7pt + rule)

= Introduction
On a day when the U.S. Treasury sells both three- and six-month bills, which sale attracts more dollars of bids for each dollar accepted? The shorter bill returns cash to investors sooner, but Treasury may also sell more of it. Dividing bids by awards puts bidding volume in proportion to the size of each sale.

Greenwood, Hanson and Stein (2015) argue that short-term government debt provides monetary services to investors and that the Treasury trades off that benefit against refinancing risk. Their argument concerns the value of short debt. Auction coverage measures the volume submitted relative to the amount accepted at a particular sale. The U.S. Government Accountability Office (2026, pp. 31–32) uses coverage to compare broad security classes and weights its moving averages by offering size. The weekly bill schedule makes a different comparison possible. Matching the two issues sold on the same date holds the day’s market background in common while allowing Treasury to sell different amounts at each maturity. Each auction date receives equal weight.

Across #all.dates dates, the 26-week bill had higher coverage on #all.higher_26w (#pct(all.higher_26w_pct)). The median within-date difference corresponds to #cents cents more bid per dollar accepted at the 26-week sale. The shorter bill nevertheless attracted more dollars of bids per auction on average.

= Data and sample
The Bureau of the Fiscal Service’s historical _Treasury Securities Auctions Data_ export contains #thousands(flow.at(0).count) records. Each source record describes an issuance or reopening. Each observation in the analysis is an auction date with one sale of each maturity. Selection uses the actual auction date. From January 2019 through December 2025 there are #thousands(flow.at(1).count) auction records, of which #thousands(flow.at(2).count) are bills. Removing cash-management bills leaves #thousands(flow.at(3).count) regular bills. Selecting the two advertised terms leaves #flow.at(4).count auctions. All find a same-day partner.

== Identifying comparable sales
A reopening can reuse a security identifier (CUSIP). The cleaning code therefore checks duplicates using CUSIP together with issue date, then checks that each auction date contains at most one sale of each selected term. Joining the two maturities on auction date gives one pair in every week from 7 January 2019 to 29 December 2025, including weeks in which the sale moved to Tuesday.

The advertised term matters. For example, Treasury described the 1 April 2024 sale of CUSIP #example.cusip_13w as a 13-week bill even though it matured #example.term_days_13w days after issue (Treasury, 2024a). Selecting bills with exactly 91 or 182 days to maturity would omit #paired-summary.excluded_by_exact_days eligible auction records. Both source fields for the advertised term agree on all selected sales.

#caption("Table 1", [Size and coverage of individual auctions])
#block(width: 100%)[
#set text(size: 10.6pt)
#table(columns: (0.85fr, 2.1fr, 0.85fr, 0.85fr, 0.85fr, 0.85fr), align: (left, left, right, right, right, right),
  inset: (x: 5pt, y: 3.8pt), stroke: none,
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

#pagebreak()
= Methods
For each bill, coverage is the published bid-to-cover ratio. The numerator includes competitive tenders, noncompetitive tenders and the reported noncompetitive foreign and international monetary authority bids. The denominator is the corresponding accepted subtotal. SOMA rollovers are excluded from both. On the 13-week bill auctioned on 1 April 2024, #dollars(float(example.tendered_usd_13w) / 1e9) billion was tendered against #dollars(float(example.accepted_usd_13w) / 1e9) billion accepted, giving #example.bid_to_cover_13w. The 26-week release reports #example.bid_to_cover_26w, so the gap that enters the analysis that day is #fixed(example.coverage_gap_13w_minus_26w, 2) (Treasury, 2024b, 2024c). Recalculation from the dollar subtotals agrees with all #flow.at(4).count published ratios after rounding to two decimals.

== Matched comparison
For date $t$, let $C_(13,t)$ and $C_(26,t)$ denote the published ratios. The observation of interest is $G_t = C_(13,t) - C_(26,t)$. A negative gap means more dollars bid per dollar accepted on the 26-week bill. The median is calculated from those date-level gaps. Taking the difference of two separate medians would discard the pairing. Each date contributes once to the median, the mean, and the shares above, below and exactly at zero. The primary comparison uses Treasury’s two-decimal ratios and counts ties in every share denominator. A precision check repeats the calculation using the underlying dollar subtotals before rounding.

= Results
#caption("Table 2", [Within-date coverage gaps and frequency of higher coverage])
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

The median gap was #fixed(all.median_gap, 2), and the mean gap was #fixed(all.mean_gap, 3). The 26-week bill had higher coverage on #all.higher_26w dates, the 13-week bill on #all.higher_13w, and the two had the same published ratio on #all.tie dates. Before rounding, the 13-week bill edges ahead on #paired-summary.published_ties_higher_13w_unrounded dates recorded as ties. The 26-week bill still leads on #paired-summary.higher_26w_unrounded dates, and the unrounded median gap is #fixed(paired-summary.median_gap_unrounded, 3).

Table 1 shows why raw bidding volume gives a different impression. The shorter bill attracted #dollars(measure("13","Tendered (USD bn)").mean) billion per auction on average, compared with #dollars(measure("26","Tendered (USD bn)").mean) billion for the longer bill. The Treasury also accepted more at the shorter maturity, averaging #dollars(measure("13","Accepted (USD bn)").mean) billion versus #dollars(measure("26","Accepted (USD bn)").mean) billion. The two rankings can reverse on the very same day. On #paired-summary.more_13w_bids_higher_26w_coverage of #all.dates dates (#pct(paired-summary.share_pct_more_13w_bids_higher_26w_coverage)), more bid dollars went to the 13-week bill, yet the 26-week bill had higher coverage. On those dates Treasury accepted proportionally more dollars at the shorter maturity.

The annual results put the pooled median in perspective. In 2020 the 26-week bill led on #year("2020").higher_26w of #year("2020").dates dates, with a median gap of #fixed(year("2020").median_gap, 2). In 2023 the corresponding median was #fixed(year("2023").median_gap, 3). The median favoured the longer bill in every calendar year. These comparisons leave open why the size of its advantage varied.

#pagebreak()
#caption("Figure 1", [Distribution of same-day coverage gaps])
#image("../output/figures/figure1_gap_distribution.svg", width: 100%,
  alt: "Histogram of weekly coverage gaps. More dates lie on the negative, 26-week-higher side. A diamond at zero shows the ties.")
#note([Each bar counts dates in a 0.10-wide interval on one side of zero. For example, the first positive bar covers 0.01 through 0.10. The black diamond at zero records the #all.tie tied dates separately. A negative gap favours the 26-week bill.])

On #paired-summary.within_ten_cents dates (including ties) the two coverage ratios were within ten cents per dollar of each other. The middle half of the gaps runs from #fixed(paired-summary.p25_gap, 2) to #fixed(paired-summary.p75_gap, 2) dollars bid per dollar accepted. The 26-week advantage at the lower quartile is appreciably larger than the 13-week advantage at the upper quartile.

= Conclusion
For these regular bill sales, the 26-week maturity more often attracted more bids per dollar accepted, while the 13-week maturity received more tendered dollars on average. Same-day matching gives these statements a common set of auction dates. It cannot tell whether a coverage difference came from investors’ maturity preferences, the amount offered, or the rates at which bids were submitted. Coverage also gives no direct measure of borrowing cost or the number of distinct bidders.

The reported statistics describe the complete set of eligible dates in this period. There are no sampling standard errors or tests of significance, and adjacent weeks can share market conditions. A question about borrowing costs would require comparing auction rates with an appropriate maturity-specific market benchmark.

== References
#set text(size: 9.8pt)
#set par(spacing: 0.42em)
Greenwood, R., S. G. Hanson and J. C. Stein (2015). #link("https://ideas.repec.org/a/bla/jfinan/v70y2015i4p1683-1722.html")[A comparative-advantage approach to government debt maturity]. _Journal of Finance_ 70(4), 1683–1722.

U.S. Government Accountability Office (2026). #link("https://www.gao.gov/assets/gao-26-107529.pdf")[_Federal Debt Management: Treasury Is Meeting Borrowing Needs but the Deteriorating Fiscal Outlook Poses Risks_]. GAO-26-107529, March.

U.S. Treasury, Bureau of the Fiscal Service. #link("https://fiscaldata.treasury.gov/datasets/treasury-securities-auctions-data/treasury-securities-auctions-data/")[_Treasury Securities Auctions Data_], historical table. Accessed 24 November 2026.

U.S. Treasury (2024a–c). #link("https://www.treasurydirect.gov/instit/annceresult/press/preanre/2024/A_20240328_1.pdf")[13-week offering announcement], 28 March. Auction results for #link("https://www.treasurydirect.gov/instit/annceresult/press/preanre/2024/R_20240401_2.pdf")[the 13-week bill] and #link("https://www.treasurydirect.gov/instit/annceresult/press/preanre/2024/R_20240401_1.pdf")[the 26-week bill], 1 April.
