# KP Pharmacy Finance Demo: Synthetic Data Dictionary

**Generator:** `sas/generate_pharmacy_data.sas`, version `KPRX-1.1.2`, seed `20261217`
**Status:** 1.0.0 built and validated on December 17, 2026. 1.1.1 (two GLP-1 NDC packages added) built and validated on December 18, 2026 (see `KP_RX_TEST_RESULTS.md`, section 10)
**Storage:** SAS library `KPRX` = `<SAS home>/kp_rx_demo/data` on the Viya compute server (not in Git). Rebuild any time by submitting `sas/run_full_build_job.sas`, which runs the setup and then `sas/run_full_build.sas`.

**All data is synthetic.** No KP data, PHI or real product data is used. Product codes are invented: every GPI code starts with `00` and every NDC uses labeler `00000`, which are not assigned to real products. Drug labels use placeholder names (Agent A, Biologic B and so on). Since 1.1.2, labels, column labels and the version string no longer carry a "Syn" or "synthetic" tag, so on-screen output stays clean; the presenter states that the data is synthetic. Dollar amounts are not KP figures.

---

## 1. Tables

| Table | Grain | Rows | Used by |
|---|---|---:|---|
| `RX_CATEGORY` | category | 7 | generator, budget assumptions |
| `RX_DRUG_MASTER` | NDC | 33 | generator, lineage checks |
| `RX_MEMBER_MONTH` | month | 60 | Scene 3 candidate predictors |
| `RX_DRUG_MONTH` | scenario × month × NDC | 2,267 (1,883 actual + 384 budget) | Scene 1 (and Scene 3 target, via summing) |
| `RX_MONTHLY_HISTORY` | month | 60 | Scene 3 target and predictors |
| `RX_GEN_DIGEST` | output table | 3 | rerun determinism test |

### Key and units

- **Unique key** of `RX_DRUG_MONTH`: `scenario` + `month` + `ndc` (tested: 0 duplicates).
- **Hierarchy:** `category_code` → `gpi10` → `gpi14` → `ndc`. Three GPI-14s have two NDCs each, so GPI-14 and NDC views differ:
  - Immunology Biologic A: pen and syringe (separate generated products).
  - GLP-1 Agent A pen: single-pen NDC `00000110101` and 3-pen carton NDC `00000110102`.
  - GLP-1 Agent B pen: single-pen NDC `00000120101` and 3-pen carton NDC `00000120102`.
- **GLP-1 package splits (added in 1.1.x):** after all random draws, the generated Agent A and Agent B pen rows are split between the two packages with a fixed share, so every drug, GPI-14, category and monthly total is the same as in 1.0.0. Both packages have the same price per 30-day fill. Agent A's carton share is 30% through Dec 2025 and rises 2.5 points a month in 2026 (57.5% in Nov 2026); the budget keeps the Dec 2025 share of 30%. Agent B's carton share is 35% throughout. The carton rows in `RX_DRUG_MASTER` copy the parent's generator parameters; only NDC and label differ. The Scene 3 target (`RX_MONTHLY_HISTORY.actual_spend`) is summed from the rows **before** the split, so it is bit-for-bit the 1.0.0 target; it still equals the sum of the `RX_DRUG_MONTH` actual rows within $0.005 (tested every month). Summing the split rows instead changed Scene 3's input selection (see the test results, section 10.2).
- **Quantity unit:** `RX30`, meaning 30-day-equivalent fills. Every category uses this one unit, so quantities add up within a category (tested).
- **Currency:** US dollars. Each row's spend is rounded to cents. Unit prices are derived, never stored independently.

## 2. `RX_DRUG_MONTH` fields

| Field | Type | Definition |
|---|---|---|
| `scenario` | char 8 | `actual` or `budget`. `budget` is the **synthetic drug-level budget**: it is not a forecast. |
| `month` / `month_key` | date / `YYYY-MM` | First day of the month. |
| `category_code`, `category` | char | Seven therapeutic groupings (GLP1, INSUL, ONCO, IMMU, CARD, RESP, BEHV). |
| `gpi10`, `gpi14`, `ndc` | char | Synthetic identifiers (see above). |
| `drug_label` | char | Placeholder drug name, for example "GLP-1 Agent A pen". |
| `unit` | char | `RX30`. |
| `quantity` | num | 30-day-equivalent fills dispensed (0 allowed; never negative or missing). |
| `spend` | num | USD paid amount, rounded to cents. 0 when quantity is 0. |
| `unit_price` | num | `spend / quantity` when quantity > 0; **missing** when quantity is 0, because no price can be observed. |
| `source_version` | char | Generator version. |

**Months:** actual rows run from Dec 2021 to Nov 2026 (60 months). Budget rows run from Jan to Dec 2026 (12 months). The default Scene 1 analysis month is **2026-11**, which has both.

## 3. How the actual rows are generated

For each drug and month the generator computes the following (all parameters are in the program's datalines):

```
quantity = round( base_qty × days_in_month/30.4375 × seasonality × utilization trend
                  × (members / Dec-2021 members)
                  × (1 + beta_age65 × (65+ share / Dec-2021 65+ share − 1))
                  × (1 + beta_medicaid × (Medicaid share / Dec-2021 Medicaid share − 1))
                  × scenario event factor × exp(noise) )
price    = base price × (1 + annual list increase)^(January steps) × event factor × exp(small noise)
spend    = round(quantity × price, 0.01)
```

- **Noise:** normal draws from `call streaminit(20261218)`, drawn for every drug-month in a fixed order, so reruns are identical (tested by MD5 digest and PROC COMPARE).
- **Gender has no effect** on utilization in this generator. That is deliberate and disclosed. Any apparent forecasting gain from gender in Scene 3 is chance or correlation with other trends.
- **Membership and age do affect utilization**, through the formula above. This is a realistic per-member structure, not a tuned "winner". Whether that makes them useful **forecast inputs** is what Scene 3 tests, because their future values must themselves be projected.

### Scenario events (they create the variance story; the calculations derive the results)

| Event | Product(s) | What happens |
|---|---|---|
| `ACCEL` | GLP-1 Agent A pen | Extra 2.5% per month utilization growth from Jan 2026 (a demand surge not in the budget). |
| `PRICE_JUL26` | GLP-1 Agent B pen | Price +6% from Jul 2026. |
| `RAMP6` | GLP-1 Agent E pen | **New product** launched Jul 2026 (not budgeted), ramping up over 6 months. |
| `PRICE_CUT26` | Basal Insulin A | Price cut 30% from Jan 2026 (budget assumed +2%). |
| `BIOSIM_LOSS` / `RAMP18` | Immunology Biologic A (2 NDCs) / Biosimilar A1 | Biosimilar launched Mar 2025 and takes up to 45% of the brand over 18 months. |
| exit | Oral Oncology Agent C | **Last dispensed Aug 2026**: no actual rows from Sep 2026, but still in the budget. |
| zero quantity | Oral Oncology Agent D | Row recorded for Nov 2026 with **quantity 0** (a shortage). |

## 4. How the synthetic budget is built (Scene 1 comparator)

The budget uses only information available in Dec 2025, when it would have been set (tested: budgeted NDCs = NDCs dispensed in Dec 2025):

- **Products:** every NDC with quantity > 0 in Dec 2025 is budgeted for all of 2026. Products launched later are not in the budget (entrants). Products that exit in 2026 stay in it (exits).
- **Quantity:** the same month of 2025 (or Dec 2025 if the product had no row that month) × (1 + `bud_util_growth`), rounded.
- **Price:** the Dec 2025 actual unit price × (1 + `bud_price_incr`).

| Category | Planned utilization growth | Planned price increase |
|---|---:|---:|
| GLP1 Diabetes - GLP-1 Agonists | 15% | 4% |
| INSUL Diabetes - Insulins | 1% | 2% |
| ONCO Oncology - Oral Agents | 6% | 6% |
| IMMU Immunology - Specialty Biologics | 4% | 5% |
| CARD Cardiovascular | 2% | 0% |
| RESP Respiratory - Inhalers | 1% | 3% |
| BEHV Behavioral Health | 3% | 2% |

These are **synthetic finance assumptions, approved by Jeff on December 18, 2026** after a check against public drug-trend sources ([`demo/BUDGET_ASSUMPTION_CHECK.md`](demo/BUDGET_ASSUMPTION_CHECK.md)). They are illustrative, not KP planning rates.

## 5. Scene 3 tables

### `RX_MEMBER_MONTH` and `RX_MONTHLY_HISTORY`

| Field | Definition | Notes |
|---|---|---|
| `actual_spend` | Sum of `spend` over all `actual` rows in `RX_DRUG_MONTH` for the month | **Same records** as Scene 1. Reconciled all 60 months to 0.005 USD (tested). |
| `members` | Total enrolled members = commercial + Medicare + Medicaid + Exchange | Medicaid declines Apr 2023 to Jun 2024 (a redetermination-style unwinding); Exchange steps up each January. |
| `share_lob_medicare`, `share_lob_medicaid`, `share_lob_exchange` | Segment members / total members | **Commercial is the omitted reference share.** |
| `share_age_0_17`, `share_age_45_64`, `share_age_65p` | Members by age band / total, mixed from fixed age profiles per line of business plus small noise | **18-44 is the omitted reference share.** |
| `share_female` | Female members / total | **Male is the omitted reference.** Varies very little (about 0.518 to 0.523). |

The full shares, including the reference categories, are in `RX_MEMBER_MONTH`. Shares in each set add to 1 (tested).

**Collinearity warning** (actual correlations, Dec 2021 to Nov 2025): Medicare share vs 65+ share 0.998; Medicaid share vs 0-17 share 0.995; spend vs Medicare share 0.954. Most of this is shared trend. See `demo/results/s3_predictor_profile.csv`.

### Forecasting tables (built by `sas/prepare_forecast_inputs.sas`)

| Table | Grain | Definition |
|---|---|---|
| `S3_PREDICTOR_PROJECTIONS` | origin × month × variable | Each predictor projected 12 months ahead with PROC ESM `MODEL=LINEAR` (Holt), fitted **only on months up to that origin**. Stores the method, training window and version. |
| `S3_MODEL_INPUT` | origin × month | `y` = actual spend up to the origin, **missing after it**. Predictors are observed up to the origin and **projected** after it (`input_source`). The holdout actual is not in this table. |
| `S3_VF_INPUT_O48` | month (60) | The origin-48 slice for Visual Forecasting. Also saved as `CASUSER.KPRX_S3_VF_INPUT_O48.sashdat`. |

**Forecast origins** (month index): 36 = Nov 2024, 40 = Mar 2025, 44 = Jul 2025, **48 = Nov 2025 (primary)**. The primary holdout is Dec 2025 to Nov 2026 (12 months, never used for any choice). The horizon is 12 months at every origin.

## 6. Inclusion and rounding rules (shared actual-spend contract)

- **Included:** every synthetic outpatient drug row with `scenario = 'actual'`. There are no returns, reversals or adjustments in this synthetic scenario.
- **Rounding:** spend is rounded to cents at row level. Every calculation then runs at full precision and is rounded only for display. Reconciliation tolerance is **0.005 USD**.
- **Lineage:** drug rows → category totals → monthly total → Scene 3 target. All 60 months agree (`demo/results/recon_scene1_scene3.csv`).

## 7. Output tables written by the analysis programs

| Prefix | Program | Contents |
|---|---|---|
| `VAR_*` | `calculate_variances.sas` | total, category (ranked), checks |
| `PVM_*` | `analyze_spending_drivers.sas` | drug, category, total, **exceptions** (observed versus assigned prices), exception summary, checks |
| `CONTRIB_*` | `identify_drug_contributors.sas` | NDC and GPI-14 rankings, checks |
| `INV_*` | `run_spending_investigation.sas` | checks for the run, one-row status, run log |
| `VALIDATION_*`, `RECON_*`, `S3_*`, `BUILD_STATUS` | validation and Scene 3 programs | test results and model outputs |
