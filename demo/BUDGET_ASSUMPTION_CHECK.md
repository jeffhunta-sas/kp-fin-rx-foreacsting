# Synthetic Budget Rates: Check Against Public Sources

**Checked:** December 18, 2026, by Claude Code, using web searches of public reports and news coverage.
**Purpose:** Without a pharmacy finance expert, confirm the synthetic budget rates in `KP_RX_DATA_DICTIONARY.md` section 4 don't look obviously wrong to a pharmacy finance audience.
**This is not validation by an expert,** and the rates are not KP rates.

## How to read this

- Most public figures are **list prices** or **PBM/employer trend**. Kaiser Permanente runs its own pharmacies and buys differently, so its real rates may differ.
- Several numbers come from news summaries of reports, not the full reports. Confidence is **moderate**.
- Sources measure different things (spending, prescriptions, list price, net price), so they give ranges, not exact answers.

## Overall benchmarks

| Measure | Public figure | Source |
|---|---|---|
| Brand drug list price increase, January 2026 (median) | 4% (same as 2025) | 46brooklyn, via [NPR](https://www.npr.org/2026/01/16/nx-s1-5678915/trumprx-pharma-drug-price-deals-list-prices) |
| Brand average list price growth, 2025 | 3.5%; net prices declined | [Drug Channels](https://www.drugchannels.net/2026/01/us-brand-name-drug-prices-fell-in-2025.html?hl=en&m=0) |
| Projected pharmacy price inflation (hospital purchasing) | 3.35% for 2026; 3.54% for 2027 | Vizient, via [BusinessWire](https://www.businesswire.com/news/home/20250729180070/en) and [Becker's](https://beckershospitalreview.com/pharmacy/pharmacy-prices-to-rise-3-54-in-2027-vizient) |
| Overall pharmacy trend, one PBM | 8.4% (7.9% without GLP-1s) | Navitus, via [Managed Healthcare Executive](https://www.managedhealthcareexecutive.com/view/navitus-specialty-drugs-and-glp-1s-continue-to-drive-drug-trend) |
| Consumer price index, prescription drugs | −3.1% year over year (July 2026) | [Axios](https://axios.com/2026/08/17/drug-prices-medicare-trump) |

## Category by category

| Category | Our growth / price | Public evidence | Verdict |
|---|---|---|---|
| GLP-1 | 15% / 4% | Diabetes GLP-1 spending +16.5% a year ([PBMI 2026](https://www.managedhealthcareexecutive.com/view/growth-of-glp-1-therapies-has-reshaped-the-market-pbmi-2026)). One plan-sponsor group saw +18% more diabetes patients on GLP-1-driven therapy ([Truveris](https://truveris.com/managing-glp-1-coverage/)). Median brand list increase 4%. | **Plausible.** Growth could fairly be higher, which only strengthens the "under-budgeted GLP-1" story. |
| Insulins | 1% / 2% | List prices cut 70-78% in 2023-2024 by Lilly, Novo Nordisk and Sanofi; net effect for plans much smaller ([CBS News](https://www.cbsnews.com/miami/news/more-americans-can-now-get-insulin-for-35), [Verywell via Yahoo](https://www.yahoo.com/lifestyle/verywell-report-insulin-price-cuts-014901247.html)). | **Plausible, slightly high.** Flat or negative price would also be defensible. |
| Oncology (oral) | 6% / 6% | Prime: oncology costs +9% with stable use ([Mercer/Prime summary](https://trial.medpath.com/news/pharmacy-benefit-trends-shaping-2026-glp-1-expansion-biosimilar-savings-and-shifting-anti-inflammatory-prescribing)). Navitus: oncology use +7.3%. Vizient oncology price +4.1% ([HIT Consultant](https://hitconsultant.net/?p=97126)). | **Plausible.** The combined ~12% matches published oncology trend. |
| Immunology | 4% / 5% | Biosimilars for Humira, Remicade and Stelara lowered costs; some plans had **negative** trend; Navitus −$0.46 per member per month ([MedPath summary](https://trial.medpath.com/news/pharmacy-benefit-trends-shaping-2026-glp-1-expansion-biosimilar-savings-and-shifting-anti-inflammatory-prescribing)). Vizient autoimmune price +4.1% (hospital). IQVIA expects immunology growth to slow ([IQVIA](https://www.iqvia.com/insights/the-iqvia-institute/reports-and-publications/reports/the-global-use-of-medicines-outlook-through-2029)). | **Most likely to draw a question.** +5% price is high for a payer in 2026. See below. |
| Cardiovascular | 2% / 0% | Mostly generics; generic prices mostly fell, with some year-over-year increases in 2025 ([46brooklyn](https://www.46brooklyn.com/research/are-drug-prices-going-up-or-down-depends-upon-benchmark)). | **Plausible.** |
| Respiratory | 1% / 3% | 2024-2025 inhaler list price cuts (Advair −20% to −50%) and $35 out-of-pocket caps ([KFF Health System Tracker](https://www.healthsystemtracker.org/spending/how-recent-manufacturer-savings-programs-may-impact-individual-out-of-pocket-spending-on-asthma-and-copd-inhalers/), [Allergy & Asthma Network](https://allergyasthmanetwork.org/news/drug-company-asthma-inhaler-price-cap/)). | **Plausible, slightly high.** Flat price would also be defensible. |
| Behavioral health | 3% / 2% | Mostly generics; about 19% of commercial members fill an antidepressant ([Mass. HPC](https://masshpc.gov/sites/default/files/Datapoints_BH%20Rx_34_1.pdf)); England: items +2%, cost −1% ([NHSBSA](https://www.nhsbsa.nhs.uk/cy/node/14563)). | **Plausible.** |

## The immunology rate

The synthetic data already includes a biosimilar shift in immunology (`BIOSIM_LOSS` in `generate_pharmacy_data.sas`). Actual immunology spend ends **8.3% under budget**, mostly as **mix** (−$973,525). So the budget's +5% price assumption tells a coherent story: the budget didn't fully anticipate biosimilar switching.

The risk: an informed viewer may ask why a 2026 budget assumed +5% when biosimilars have been on the market since 2023.

## Recommendation

**Keep the rates as they are.** None is outside what public sources support. The three that look a little high (immunology, insulin, respiratory) all produce under-budget results that the price-volume-mix split explains, which is a realistic finance story.

Changing a rate would mean regenerating the data, rerunning all tests, and updating every dollar figure in the prompts, runbook and approved results.

**Presenter line:** "These budget rates are illustrative, informed by public trend reports. They are not Kaiser Permanente's. The program takes them as inputs, so you could rerun this with your own planning assumptions."
