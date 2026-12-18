# Kaiser Permanente Pharmacy Finance: SAS Viya AI Demonstration Implementation Plan

**Status:** Revised working plan for technical build and review (December 17, 2026)  
**Customer:** Kaiser Permanente, National/KPWA Pharmacy Finance  
**Primary discovery contact:** Victor (Vic) Bloomfield, Financial Analyst  
**Discovery:** December 16, 2026  
**Demonstration:** January 6, 2027  
**Session:** 90 minutes remote; 60 minutes maximum prepared presentation and demos, 30 minutes questions and discussion  
**Owner:** Jeff Hunter, SAS  
**Presentation and slide development:** Microsoft Copilot / PowerPoint  
**Technical build and testing:** Claude Code with working SAS Viya and SAS MCP Server

**Evidence convention:** Customer statements below are drawn from the December 16 KPWA discovery transcript. Demo designs are proposals, not confirmed KP requirements. Unverified product behavior is marked for testing. This plan is intended for colleagues and Claude Code; it is not itself a customer-facing slide deck.

---

# 1. Customer Context and Demonstration Objectives

## 1.1 Customer Background

KP pharmacy finance uses SAS for budgeting, forecasting, rate setting, and forecast-to-actual and budget-to-actual analysis. Vic uses SAS 9, PROC SQL, and PROC ESM, often Holt-Winters exponential smoothing. His workflow retrieves Oracle data, prepares monthly pharmacy series, generates forecasts, exports CSV/Excel results, and incorporates clinical pharmacy review and adjustments before national reporting. Vic reports that his existing forecasts are generally useful; this demonstration should extend, not disparage, his process.

Other regional finance analysts often use per-member-per-month (PMPM) metrics and year-over-year changes. Vic's near-term interest is sharing more advanced forecasting with these teams, not necessarily replacing their established methods. KP is adopting GitHub Copilot and moving data toward Databricks. Vic is pursuing Viya access and wants to understand what Viya adds to GitHub Copilot and his existing SAS work.

## 1.2 Business Goals

1. **Improve pharmacy forecasting and financial analysis.** Evaluate which candidate variables actually improve forecasts. Vic questioned membership and line of business as predictors and suggested exploring age, gender, and other inputs without assuming the outcome.
2. **Better understand pharmacy spending changes.** Investigate budget/forecast-to-actual variances, especially price, volume, and mix; explore drug-level detail such as GPI-14 and National Drug Code (NDC) where manual insight generation is difficult.
3. **Make advanced analytics more accessible across teams.** Enable regional analysts to benefit from reusable forecasting and reporting capabilities without requiring each person to have Vic's SAS programming expertise, while retaining human review.

## 1.3 Current Challenges and Constraints

| Challenge | Discovery-based understanding |
|---|---|
| Forecast-driver uncertainty | Need evidence about which inputs improve pharmacy forecasts, rather than treating membership or line of business as inherently predictive. |
| Detailed spending investigations | Price-volume-mix and drug-level data are difficult to interpret manually at scale. |
| Manual handoffs | Forecasts move through CSV/Excel, pharmacy operations review, adjustments, and national templates. |
| Sharing advanced methods | Regional analysts generally rely on simpler forecasting methods and may not use SAS time-series techniques. |
| Trust in AI-generated work | Vic wants to inspect generated SAS code and verify results before relying on them. |
| Platform transition | Oracle data is expected to move toward Databricks; GitHub Copilot is being adopted; Viya access is being pursued. |

No quantified productivity target, formal project sponsor, or implementation deadline beyond the demonstration was established.

## 1.4 Potential Business and Analytical Needs

1. Investigate outpatient pharmacy spending differences using an auditable price-volume-mix decomposition where a valid drug-level comparator exists. **The demonstration uses a synthetic drug-level budget by default**; Vic's actual work also includes forecast-to-actual analysis.
2. Rank category, GPI-14, and NDC contributors to a variance without confusing contribution with causation.
3. Use GitHub Copilot to orchestrate *validated* SAS routines through supported MCP tools, with selected simple exploratory SAS code generated live only after human review.
4. Use embedded Viya Copilot to explain, document, and adapt the exact investigation code used in Scene 1; preserve independent tests.
5. Separately assess whether membership, line of business, age composition, or gender composition improve out-of-sample pharmacy-spending forecasts.
6. Make trusted analytical assets easier to inspect and reuse across analysts and regions.

These are proposed demo needs derived from the discovery, not final KP implementation requirements. The transcript's price/volume/mix request concerns explanation of observed deviations; predictor evaluation concerns future accuracy. They are different analyses.

## 1.5 Demonstration Goal

**Overall objective:** Show how GitHub Copilot can guide an analyst through a reconciled spending-variance investigation while SAS Viya performs trusted calculations; how Viya Copilot can make that calculation code understandable and maintainable; and, in a separate prepared Visual Forecasting scene, how candidate predictors can be tested objectively.

The three questions:

1. **What happened?** Can GitHub Copilot use SAS MCP Server and validated SAS routines to find the source of a monthly outpatient pharmacy spending variance, including price, volume, mix, and selected drug contributors?
2. **Can we trust and reuse the analysis?** Can SAS Viya Copilot help another analyst understand, safely adjust, and verify the approved investigation program?
3. **What predicts future spending?** Can SAS Visual Forecasting compare historical-spending-only forecasts with models using membership, line-of-business composition, age composition, and gender composition, and show which inputs (if any) improve held-out accuracy?

**Intended takeaway:** SAS calculations, inspectable code and reconciliation—not AI prose—are the evidence. Human analysts remain responsible for data definitions, approval, business interpretation, and operational adjustments.

## 1.6 Demonstration Scope and Intended Proofs

| Demonstration | Intended proof | Artifact / boundary |
|---|---|---|
| **1. GitHub Copilot + SAS MCP Server** | Multi-step, analyst-led investigation: **synthetic drug-level budget-to-actual** variance, category ranking, mathematically reconciled price-volume-mix effects, and selected GPI-14/NDC drill-down using prepared SAS routines. A drug-level forecast is only a separately validated alternative. | Validated SAS programs, logs, tables, check report, and approved saved orchestration program. Copilot may generate **simple exploratory code** after review; core decomposition is prevalidated. |
| **2. SAS Viya Copilot** | Explain the **actual saved Scene 1 SAS investigation program**, clarify zero-quantity/new-drug handling, and propose a reviewed enhancement such as category percent contribution. | Preserve original and modified versions; test both; only show embedded actions verified in installed version. |
| **3. SAS Visual Forecasting** | A pre-executed project compares the independent ESM baseline, a no-input ARIMAX control, and controlled ARIMAX candidate-input configurations (membership, line-of-business composition, age composition, gender composition, grouped and combined). Show model accuracy and, where supported, automatic input-selection results. | Use actual same-period holdout results and inspected model outputs—not a synthetic preselected winner or an MCP-created project. Predictive association does not establish causation. |

**Shared story and selected comparator:** One canonical, versioned SAS-generated *synthetic* pharmacy scenario with consistent dates, dollars, counts, drug identifiers, and aggregate series. **Scene 1 defaults to budget-to-actual**: a documented drug-level synthetic budget with quantities and prices is compared with actuals for the same month and units. This is a design choice, not a claim that Vic supplied a budget. Use *forecast-to-actual* only if Claude Code later produces a defensible, independently validated drug-level forecast with matching quantities/prices and reconciliation, and Jeff explicitly approves changing the story, prompts and slides. Scene 3's independent ESM benchmark is never treated as Scene 1's comparator. Across overlapping months, drug-level **actual** spend summed through category to month must exactly agree, within documented rounding tolerance, with Scene 3's monthly actual-spend target; no artificial price/quantity relationship need be imposed on candidate forecasting predictors. Never infer PVM from a total-only forecast.

**Outside this build:** Production KP data or migration; live Oracle/Databricks integration; fully autonomous production agents; a regional self-service application; untested Viya Copilot or MCP capabilities; dedicated RAM, Agentic AI Accelerator, or AI Navigator demos. Full drug-universe production-scale PVM is out of scope: the scene uses a limited, defensible synthetic drug sample with an exact decomposition and documented exceptions. Mention synthetic status in the introduction and never present values as KP results.

## 1.7 What KP Should Leave Understanding

- A conversational interface can direct a chain of SAS calculations, inspect a log, and investigate selected outliers, while complex finance methods stay in validated routines.
- The price-volume-mix components reconcile by an explicitly stated method. This explains *arithmetic differences*, not necessarily clinical or causal reasons.
- A reviewer can inspect the actual analytical code, make a controlled change, and rerun validation before reuse.
- Visual Forecasting can compare controlled external-input configurations on a common holdout and inspect selected inputs; the no-input ARIMAX control separates model-family differences from predictor effects. Synthetic findings cannot establish what drives KP spending.
- Reusable analytics could help regions in the future, but no multi-region solution is being delivered.

This is a technical demonstration and continuation of discovery, not a production proof of concept.

---

# 2. Presentation Structure

## 2.1 Main Message and Supporting Points

**Main message:** SAS Viya can turn Vic's familiar pharmacy analytics into a transparent, reusable investigation guided by GitHub Copilot, supported by embedded code assistance, with separately tested predictive forecasting.

1. Start from Vic's stated variance-analysis challenge: identify price, volume, and mix in outpatient spending differences.
2. Put a repeatable SAS financial method behind external AI orchestration and review its outputs.
3. Demonstrate understanding and maintaining that *same program* through Viya Copilot.
4. Keep forecasting driver selection as a distinct prepared Scene 3—not as proof that variance attribution and predictive association are the same.

## 2.2 Run of Show

| Elapsed | Segment | Minutes | Purpose |
|---|---|---:|---|
| 0:00-0:05 | What We Understand | 5 | Validate KP goals, challenges, and needs. |
| 0:05-0:08 | SAS Viya introduction | 3 | Establish analytical foundation and SAS continuity. |
| 0:08-0:11 | Understanding agentic AI | 3 | Briefly explain agents, models, tools, data, and guardrails. |
| 0:11-0:15 | SAS AI portfolio overview | 4 | Ground/RAM, Build/Accelerator, Connect/MCP, Accelerate/Copilot, plus AI Navigator awareness. |
| 0:15-0:19 | MCP Server introduction | 4 | Explain external AI assistant and supported SAS tools. |
| 0:19-0:34 | **Demo 1: GitHub Copilot + MCP Server** | **15** | Investigate variance via reviewed MCP/SAS routines; price, volume, mix and drug drill-down. |
| 0:34-0:37 | SAS Viya Copilot introduction | 3 | Differentiate embedded assistance from external MCP. |
| 0:37-0:47 | **Demo 2: SAS Viya Copilot** | **10** | Explain and safely enhance the saved investigation code. |
| 0:47-0:55 | **Demo 3: SAS Visual Forecasting** | **8** | Compare baseline, finance, and demographic predictor experiments; inspect retained inputs and holdout errors. |
| 0:55-1:00 | GPYD summary and discussion bridge | 5 | Connect all three scenes to KP needs, including broader access. |
| 1:00-1:25 | Ad hoc discussion and questions | 25 | Explore opportunities, limits, and customer priorities. |
| 1:25-1:30 | Next steps | 5 | Agree on focused follow-up if appropriate. |

Prepared material is capped at 60 minutes, not required to fill the time. Preserve the 30-minute discussion window.

## 2.3 Script and Slide Development Conventions

Microsoft Copilot / PowerPoint remains responsible for slides and speaker notes. The main deck keeps the opening GPYD slide, Viya overview, brief agent and portfolio overview, MCP and Viya Copilot introductions, live demos, and GPYD summary. Remove separate supporting slides for RAM, Agentic AI Accelerator, and AI Navigator; they may remain as backup. No slide inventory/status section is maintained in this implementation plan.

For each substantive slide, speaker notes should carry the purpose, takeaway, natural talk track, transition, timing, and any limits on claims. Use the same business story across scenes. The final GPYD summary returns to the business goals, including accessibility across regions, rather than repeating product names.

## 2.4 Connected Demonstration Story

**One synthetic pharmacy finance case, three related questions:** Monthly outpatient actual spending is compared with a documented drug-level **budget baseline** (the Scene 1 default). GitHub Copilot asks SAS to quantify the variance, break it down using validated drug-level price/quantity calculations, and identify contributing products. Viya Copilot then helps a colleague understand and extend the exact SAS program behind that analysis. Visual Forecasting separately tests whether candidate variables improve predictions of subsequent monthly spending.

- **Scene 1:** Investigate an observed spending variance with GitHub Copilot + SAS MCP; show reviewed SAS calculations and reconciliation.
- **Scene 2:** Open the actual saved approved *investigation* SAS program and apply a controlled, tested improvement.
- **Scene 3:** Use a separately prepared, pre-executed Visual Forecasting project on canonical monthly *actual* history to compare an independently generated ESM benchmark, no-input ARIMAX control, traditional finance inputs, and demographic inputs; inspect selected variables and actual holdout performance. Scene 1 did not produce the ESM benchmark.

The generator, period definitions, units, baseline assumptions, and drill-down hierarchy must be traceable. Manual copy/import to Viya Copilot is allowed and must be shown honestly. Each scene ends with the reuse benefit and limits for an analyst with less SAS experience.

## 2.5 Customer-Facing Demo Flow

### Demo 1: GitHub Copilot + SAS MCP Server (15 minutes)

**Question (default budget comparator):** "How does last month's outpatient pharmacy spending compare with our synthetic drug-level budget, and what accounts for the difference?" Do not prestate an overrun or change to *forecast-to-actual* unless verified results and Jeff's approval support it.

1. Introduce the synthetic **drug-level budget** and actuals, matched month, grain, and units. Show a verified GitHub Copilot VS Code Agent Mode connection to supported SAS MCP tools.
2. Prompt Copilot to inspect the data dictionary and call the **prepared, tested SAS variance routine**, passing period and comparator. Inspect total dollar/percent variance and ranked category contributors. Review any proposed code and approve execution explicitly.
3. Drill into the highest contributing category using the **validated price-volume-mix routine** and a documented fixed-order method; show the price, volume and mix components, the check that they sum to the actual-minus-baseline difference, and category-to-total reconciliation.
4. Ask which GPI-14 or NDC products contribute most; use the validated ranking routine, optionally have Copilot draft a *simple* grouped SAS query, review it before execution, then verify against the tested routine.
5. Display the SAS log and validation output, noting how zero-volume, new/discontinued drug, inconsistent unit, missing price, or unreconciled results are handled. Preserve the exact approved investigation program and results for Scene 2.

**Client boundary:** GitHub Copilot chooses prompts, invokes supported MCP actions, and interprets *returned SAS evidence*; SAS performs the computations. Neither MCP connectivity nor an LLM guarantees a callable SAS program, autonomy, privacy, or correct mathematics—test the exact invocation route. No claim that source data is never transmitted: verify client/tool payloads.

**Fallback:** Claude Code with the same supported MCP connection and validated assets; otherwise show saved code/logs/results clearly labeled as prepared, not live. Price-volume-mix is not claimed if comparator lacks drug-level reference quantity and price.

### Demo 2: SAS Viya Copilot (10 minutes)

**Question:** "Can a colleague understand and safely adapt the calculation we just used?"

1. Open the **actual saved approved Scene 1 investigation SAS program** (not a forecast comparison or unrelated sample) in a verified Copilot-enabled Viya editor; show manual transfer if needed.
2. Ask how the program loads comparable baseline and actual drug quantities/prices, computes total/category variances, calculates price/volume/mix, and handles new/discontinued products and reconciliation.
3. Request one controlled enhancement: **add each category's percentage contribution to the total dollar variance**, with a defined no-total-variance case; optionally add a clarifying comment. This is not a new decomposition method.
4. Inspect and approve the proposed change, run tests against the preserved original, check that dollar/PVM values are unchanged and percentages reconcile where defined, and demonstrate a rollback path.

**Fallback:** If the installed Copilot cannot edit reliably, use verified explanation only, show the manually prepared reviewed change and its SAS test output transparently. Do not attribute manually completed work to Copilot.

### Demo 3: SAS Visual Forecasting (8 minutes; refined)

**Question:** "Vic, you have tested whether membership helps your pharmacy forecast and questioned line of business. Can we use Visual Forecasting to test whether either helps—and whether age or gender composition adds predictive value?"

Open a **separately prepared and pre-executed** Visual Forecasting project based on synthetic monthly *actual outpatient pharmacy spending*, not Scene 1's drug-level budget/forecast comparator. The visual environment is used to configure, compare, and inspect forecasting models, especially generated ARIMAX models with external inputs where supported by the installed release. Its role is to *evaluate* candidate assumptions, not to announce that any demographic variable is inherently a driver.

| Live time | Demonstration |
|---|---|
| 2 min | Show the prepared project and independent PROC ESM/Winters baseline using historical spending alone; establish target, horizon and common holdout. |
| 2 min | Show monthly numeric candidate inputs and ARIMAX model configurations: no-input control, finance (membership + line-of-business composition), demographics (age + gender composition), and optionally all inputs. Point out verified candidate-input/automatic-selection settings. |
| 2 min | Compare actual held-out errors (MAPE where valid; MAE and bias as checks) at the same horizon. Contrast the no-input ARIMAX control with input-enabled ARIMAX to avoid attributing a model-family improvement to a variable. |
| 1 min | Open champion/candidate model details and inspect retained external inputs using the verified interface or output tables; note differences by series if present. |
| 1 min | Explain what the experiment does and does not establish, including synthetic relationships, correlated inputs, and future-predictor availability. |

**Live emphasis:** Three views—ESM historical baseline, finance variables, demographic variables—are easier to follow. The no-input ARIMAX control, individual-variable experiments and all-input experiment **must still be run and retained** for defensible drill-down. Automatic variable selection may identify useful model inputs under its settings, but it is **not** a substitute for controlled comparisons or evidence of causal effects. Show no-improvement findings rather than tuning the data toward a preferred outcome.

**Accessibility takeaway:** Visual Forecasting makes candidate-input setup, model comparison, and inspection easier to share with analysts who are not writing separate SAS forecasting programs; analysts still define valid data, verify results, and review operational adjustments. The project is not created by MCP Server or Viya Copilot. If ARIMAX generation, selection, or retained-input displays are unsupported, use only a verified, transparently labeled alternative—not an implied working feature.

## 2.6 GPYD Summary and Discussion

Return to three priorities: reconciled spending-variance insight, testable forecasting-driver hypotheses, and **making approved analytical methods accessible to other teams**. Connect each to evidence actually demonstrated and distinguish future opportunities from completed capabilities.

**Discussion question:** "Which capability would most help your team next: explaining price/volume/mix differences, maintaining trusted SAS investigations, or testing which inputs improve future forecasts?"

Likely topics include GitHub Copilot permissions, SAS 9 code migration, Oracle-to-Databricks transition, price-volume-mix analysis, clinical adjustments, driver selection, governance, and potential regional adoption.

---

# 3. Demo Build

## 3.1 Roles and Existing Environment

| Component | Role | Status |
|---|---|---|
| SAS Viya | Analytical execution platform | Working, per Jeff. |
| SAS MCP Server | Supported tool interface to Viya | Working, per Jeff. |
| Claude Code harness | Asset development, testing, and backup MCP client | Working with Viya/MCP, per Jeff. |
| GitHub Copilot in VS Code Agent Mode | Preferred live MCP client | Configuration and testing needed. |
| SAS Viya Copilot | Embedded code assistance | Exact actions to rehearse. |
| SAS Visual Forecasting | Standalone driver-analysis project | Project and output workflow to prepare/test. |
| Microsoft Copilot / PowerPoint | Slide and speaker-note authoring | Separate from Claude Code technical build. |

## 3.2 Build Architecture and Principles

- **Primary MCP path:** GitHub Copilot Agent Mode -> supported SAS MCP Server tool actions -> Viya SAS runtime -> validated investigation programs -> logs, tables, and analyst-reviewed explanation.
- **Backup path:** Claude Code -> same verified MCP actions, reference SAS routines, and test datasets.
- **Embedded path:** Saved *approved Scene 1 investigation program* -> verified SAS Viya Copilot interface -> explanation, controlled edit, independent validation.
- **Visual path:** Canonical monthly actual history -> independent ESM benchmark and separately prepared Visual Forecasting project -> predictor evaluation on held-out actuals.

**Hybrid design:** Claude Code builds, runs, and validates the complex SAS analytics before the meeting; live GitHub Copilot primarily discovers, parameterizes, calls, and follows up on these trusted routines. Optionally generate simple exploratory SAS code, subject to explicit code review. Do not claim the complex PVM algorithm was spontaneously authored by Copilot. Inspect the real MCP tool schema and program invocation mechanism; mere server connectivity does not expose every SAS file as a separate tool. Confirm payload/permission boundaries, and never assume all data remains within Viya when a client receives output.

## 3.3 Shared Synthetic Pharmacy Scenario

**Authoritative source:** A versioned and reproducible **SAS generator** creates all synthetic tables, with a data dictionary and stable keys. No KP production data, PHI, or manually staged CSV is necessary.

**Required data grains:**

- Monthly **drug-level synthetic budget** and **actual** rows: `month`, `category`, `gpi10`, `gpi14`, `ndc`, `scenario`, `quantity`, `spend`, with compatible dispensing units and price derived as `spend/quantity` for positive quantity; unique drug-period-scenario keys. Label `scenario=budget` or `actual` in all tables and screens. Only a separately validated drug-level forecast may replace the budget after explicit approval.
- Monthly category/total aggregates computed from drug rows; demonstrate overall and category variance. Budget and actual spend each reconcile to their own quantity-times-unit-price sums. **Reconcile monthly actual spending from this same canonical record population to Scene 3's monthly forecast target**, for every overlapping month, with explicit inclusion/exclusion, currency, returns/adjustments and rounding rules. Fail validation if the definitions or totals diverge.
- A **separate actual historical monthly series** (provisional 60 months) and candidate forecasting inputs. Preserve the discovery distinction: Vic said forecasting can extend up to **36 months ahead**, not that he uses three years of history. A 12-month displayed forecast is a demo assumption; choose a common later chronological holdout (provisionally 12 months, subject to seasonal-model adequacy) for Scene 3.
- For Scene 3 use monthly outpatient spending in dollars at a documented aggregate or segment grain. Supply monthly membership count; meaningful numeric line-of-business composition shares or separate segment series; age-group proportions (e.g., 0–17, 18–44, 45–64, 65+); and gender composition proportions, where credible. Do not pass a categorical label as an unencoded time-varying numeric driver, include all shares from a closed set without a reference category, or conflate segment-level forecasting with total-spend composition. Document predictor availability as of each forecast origin, plausible future values/scenarios, correlations and data lineage; no leakage.

**Synthetic narratives:** Construct a documented drug-level **budget** and actuals with independently inspectable price changes, volume changes and product-share shifts in a limited product sample; include new/discontinued products and zero-quantity cases as tests. Budget quantities/prices are explicitly synthetic assumptions, not a hidden drug-level forecast. **Do not force correlations between Scene 1 variance contributions and Scene 3's predictors**, or hard-code a winning model. A total-only ESM forecast cannot be retroactively decomposed without a documented allocation and reconciliation; Scene 3's ESM baseline is a separate time-series model.

**Price-volume-mix definition:** For each comparable drug `i`, baseline quantity `q0_i`, actual quantity `q1_i`, baseline unit price `p0_i`, actual unit price `p1_i`; `Q0=sum(q0_i)`, `Q1=sum(q1_i)`, `s0_i=q0_i/Q0`, `s1_i=q1_i/Q1` and `P0=sum(s0_i*p0_i)`. In the **fixed volume -> mix -> price order**, use:

- Volume = `(Q1-Q0)*P0`.
- Mix = `Q1 * sum_i((s1_i-s0_i)*p0_i)`.
- Price = `Q1 * sum_i(s1_i*(p1_i-p0_i))`.
- `ActualSpend - BaselineSpend = Volume + Mix + Price` (within currency rounding tolerance).

Calculate the decomposition **within each category** using that category’s `Q0`, `Q1`, and `P0`; the report’s total PVM components are **sums of the category components**, not a separate whole-population decomposition (which would allocate cross-category mix differently). At drug level within a category, attribute `volume_i=(Q1-Q0)*s0_i*p0_i`, `mix_i=Q1*(s1_i-s0_i)*p0_i`, `price_i=Q1*s1_i*(p1_i-p0_i)`. Each drug’s components sum to its `actualSpend_i-baselineSpend_i`; summing over drugs yields category components and summing categories yields the reported total. Rank both raw deltas and components. This method requires additive and comparable units and `Q0>0`, `Q1>0` for each decomposed category. For entrants without a baseline price set `p0_i=p1_i` and for exits without actual price set `p1_i=p0_i` **as an explicitly disclosed analytic convention**, assigning their effect to mix/volume rather than inventing a price change. Flag those products; never silently impute missing true prices. **Create a separate PVM exception report** keyed by month, category and drug identifiers, with entrant/exit/zero-quantity flags, baseline and actual quantities, which price is observed versus conventionally assigned, the chosen substitute value, reason code, and dollar contribution/affected spend. Disclose counts and material affected amounts alongside the reconciliation and exclude non-decomposable records from claimed PVM totals unless the report explicitly reconciles the exclusion. No conventionally assigned price may be labeled observed. If either total quantity is zero, units are not comparable, prices are missing beyond that convention, or data fail checks, **report a non-decomposable exception** rather than present a false mix residual. Note that the component amounts are order-dependent arithmetic attribution, not causal effects.

**Acceptance:** Deterministic reruns match by digest, structure, dates and key totals; no duplicate keys; both sides of the comparison agree with monthly totals; category/drug contributions sum to total; PVM components reconcile to delta (tolerance documented); disclosed edge cases pass. Scene 3 benchmark and model inputs derive from the same canonical version but remain analytically separate.

## 3.4 Workstream A: MCP + GitHub Copilot

**Claude Code must build, run, debug, and verify these actual SAS assets:**

1. `sas/generate_pharmacy_data.sas` — canonical month/drug/scenario actuals, comparator, and monthly forecasting history.
2. `sas/calculate_variances.sas` — parameterized comparison period/scenario, dollar and percentage deltas, category contributions, and totals.
3. `sas/analyze_spending_drivers.sas` — documented price-volume-mix waterfall by category/drug with explicit exceptions and reconciliation.
4. `sas/identify_drug_contributors.sas` — rank GPI-14/NDC delta and component contributors; support selected category/filter with stable tie handling.
5. `sas/validate_analysis.sas` — independent tests for totals, arithmetic, keys, edge cases, double-run determinism, and failure gating.
6. `sas/run_spending_investigation.sas` — coordinator that supplies validated period/comparator/category parameters, calls routines through actual supported SAS invocation, and writes reusable tables/logs/status.

**Invocation:** Inspect supported MCP tools, job submission and output retrieval; document precisely how GitHub Copilot discovers or executes the programs (file accessibility, SAS session paths, macro parameters, required permissions, and output-return format). Prepare prompts for the multi-step flow: total variance -> largest category -> PVM breakdown -> named GPI-14/NDC contributors -> reconcile. Run/test each path using Claude Code's existing connection, then test VS Code GitHub Copilot. Copilot cannot be assumed to call every `.sas` file as an MCP tool. Verify analyst approval before execution, not just a prompt requesting approval.

**Validation:** Independently reproduce aggregate arithmetic and the fixed-order decomposition in test cases with known expected values (pure price change, pure volume, share/mix shift, combined changes, entrants/exits, zero totals, missing prices). Check logs for unresolved ERROR/warnings, positive/negative/tied rankings, formatting and absolute tolerance (e.g., cent-level after rounding at reporting boundary). On failure, block interpretation and show exception. Preserve SAS code, logs, output data, test results, exact approved live execution program and input parameters, and screenshots.

**Acceptance:** An analyst can trace every reported value to a passing SAS calculation and validate a category/drug drill-down; reconciled results are obtained through the tested MCP route; the exact approved program is saved for Scene 2; the 15-minute live investigation and static fallback both rehearse. No unsupported claim of an autonomous agent or untested external client capability.

## 3.5 Workstream B: SAS Viya Copilot

**Build:**

1. Preserve the exact **approved Scene 1 investigation/coordinator SAS program**, its dependencies, inputs, logs, output and version; open it in the verified Viya Copilot-enabled editor (document any manual transfer).
2. Rehearse explanation of baseline and actual values, percent/dollar variance, three PVM terms, drug-level ranking, entrant/exit conventions, and exception handling.
3. Rehearse controlled edit: add `category_pct_of_total_variance = 100 * category_dollar_variance / total_dollar_variance` when absolute total variance is above the documented tolerance; otherwise missing/not applicable. Do not confuse it with a percent-of-baseline variance.
4. Inspect and explicitly approve the changed code, rerun against a fixture with known percentages, confirm original dollar totals/PVM unchanged and categories sum to 100% for a nonzero net total (including signed values), and verify zero-total exception. Preserve original and modified versions.
5. If editing is unavailable, demonstrate only verified explanation and then present a *manually prepared* patch/result clearly labeled as such; do not pretend Viya Copilot edited it.

**Acceptance:** The same actual program is opened and accurately explained, the tested enhancement is safely validated or the limited fallback is disclosed, and no code is run without inspection. Keep total 10 minutes.

## 3.6 Workstream C: SAS Visual Forecasting Predictor Experiment

**Question and target:** On synthetic monthly outpatient pharmacy actual spending in dollars, do membership, line-of-business composition, age composition, or gender composition improve **out-of-sample predictive accuracy** relative to models using historical spending alone? This tests Vic's external-variable question, not Scene 1's accounting decomposition.

**Required candidate design** (nine total configurations: ESM, a no-input ARIMAX control, and seven input-enabled ARIMAX tests):

| Label | Model/input configuration | Role |
|---|---|---|
| A | PROC ESM/Winters benchmark; historical spending only | Familiar independent baseline |
| A2 | ARIMAX, **no external inputs** | Controls for forecasting algorithm versus effect of predictors |
| B | ARIMAX + membership count | Individual membership test |
| C | ARIMAX + line-of-business shares or valid segment indicators | Individual business-composition test |
| D | ARIMAX + age-group composition | Individual age test |
| E | ARIMAX + gender composition | Individual gender test |
| F | ARIMAX + membership and line-of-business composition | Traditional finance group |
| G | ARIMAX + age and gender composition | Demographic group |
| H | ARIMAX + all eligible candidate inputs | Combined group and selection experiment |

Build all eligible configurations, not only the live three-way comparison. If the installed release cannot express one configuration, record why and use an explicitly labeled verified workaround or mark it not tested. Keep automatic ARIMAX input-selection enabled only in deliberately specified experiments; confirm exactly whether each model is forced to use assigned inputs or merely allowed to select among them. Do not claim a selection-only result proves that an input individually improves accuracy.

1. Build and validate the independently executed `sas/reference_esm_baseline.sas` from canonical monthly *actual* history, including Winters where supported; this baseline is **not** Scene 1's drug-level comparator. Keep ESM in Visual Forecasting too if supported, and document differences between software implementations.
2. Generate transparent predictor series with monthly numeric definitions and data lineage. Use membership counts, line-of-business shares or meaningful segment series, age brackets, and gender shares; omit one share per exhaustive composition to avoid exact dependence. Include realistic correlations, but do not embed a preferred winning group or retrofit data to the results. Confirm whether gender shares vary enough to test. Report unavailable candidates honestly.
3. Fix identical eligible training months, forecast origins, horizon and later untouched actual holdout for all models, provisionally 60-month history and 12-month holdout if adequate. Use **MAPE** only for positive actuals, plus **MAE** (dollars) and signed forecast bias; prefer multiple rolling origins when feasible. Compute per-period errors on the same dates and report exclusions. A single untouched holdout is the minimum; document why rolling origins are unavailable.
4. **Implement an origin-by-origin future-predictor protocol, not merely a no-leakage warning.** At each backtest forecast origin, freeze the information cutoff. Use observed membership, line-of-business, age and gender values only through that date; obtain each required future predictor from a versioned, reproducible forecast or prespecified scenario created using **only information available by that origin**. Record method, training window, future values, assumptions and generation timestamp/seed; reuse the **same predictor values and cutoff across all eligible ARIMAX configurations**. Do not train predictor projections on later months, pass realized holdout covariates as forecast-time inputs, or use holdout outcomes for selecting inputs/tuning. If the forecasting product cannot consume those projected inputs, mark the configuration unsupported or scenario-only rather than reporting a valid prospective accuracy gain. Distinguish conditional scenario results from feasible operational forecasts. Align segment/total comparisons in units and aggregation or label them noncomparable.
5. Create and execute the Visual Forecasting project ahead of the meeting. Where supported, configure generated ARIMAX and input selection; verify variable roles, `Try to use` behavior, champion rules, Interactive Modeling and actual retained-input reporting. Inspect `OUTINDEP`, `OUTEST`, `OUTSELECT`, `OUTPARM` or other outputs empirically—**none is assumed authoritative without testing the installed version**. Preserve project settings, selected-input results, model diagnostics, SAS logs/output and screenshots.
6. Produce one reconciled comparison table for all eligible models: input set, modeling method, holdout/horizon, MAPE, MAE, bias, origin-specific predictor projection/scenario version, selection/retained-input evidence and limitations. Report **incremental accuracy for B–H versus A2 (no-input ARIMAX) first** to isolate the value of inputs within one model family; then compare A2 and input-enabled variants with independent ESM (A) as a separate business benchmark. Only comparable backtests may be ranked. Preserve per-period errors and report outcomes even if predictors degrade accuracy. Do not infer cause, future KP results, or lack of business relevance from a selection decision.
7. Rehearse a **pre-executed eight-minute** sequence: 2 minutes ESM baseline, 2 minutes model/input setup, 2 minutes accuracy comparison, 1 minute retained-input inspection, 1 minute limitations and potential regional reuse. Highlight historical-only, finance-group and demographic-group views; retain B–E, H and no-input control for drill-down. Capture a clearly labeled static fallback rather than starting long pipelines live.

**Acceptance:** Canonical target/data lineage, reproducible input definitions, same-period and same-horizon errors, executed ESM and no-input ARIMAX controls, a complete ledger of eligible/configured models and their accuracy, visible verified input selections where available, and no predetermined winner. No synthetic result establishes a real KP forecast driver. Visual Forecasting remains a separate project not built by MCP/Viya Copilot.

## 3.7 Validation and Safeguards

- Only reproducible synthetic data, never KP production data or protected health information; tell audience once that the scenario is synthetic.
- No credentials or tokens in repository, screenshots, logs, or prompts; verify assistant payload/data egress policies rather than claiming no data ever leaves SAS.
- Inspect all SAS code before execution, verify execution status and logs, independently validate all financial and forecasting metrics, and block unsupported explanations.
- Preserve baseline snapshots, approved source, program hashes/versions, change history, data dictionary, and passing test evidence.
- Verify GitHub Copilot and Viya Copilot behavior in the actual installed environment. Use prepared outputs with accurate labeling when live steps fail.
- Do not claim predictor selection proves causality, extrapolate synthetic outcomes to KP, or promise unverified product roadmap/integration features.
- End prepared content by 60 minutes, retaining 30 minutes of discussion and next steps.

## 3.8 Open Decisions and Verification Checklist

| Decision / verification | Next action | Status |
|---|---|---|
| Is the Scene 1 drug-level budget correctly built and labeled? | **Budget-to-actual is the design default.** Claude Code documents and validates budget prices/quantities; Jeff approves finance assumptions and wording. A drug-level forecast is a conditional, separately approved alternative. | Design selected; budget rates approved by Jeff, Dec 18, 2026 (see `demo/BUDGET_ASSUMPTION_CHECK.md`) |
| Are unit definitions and entrant/exit PVM conventions acceptable? | Claude Code implements fixed-order method and **separate convention/exception report**; Jeff reviews finance meaning and observed-versus-assigned price labeling. | Approved by Jeff, Dec 18, 2026 (see `demo/BUDGET_ASSUMPTION_CHECK.md`) |
| Do data, variance, PVM and drug-level totals reconcile? | Run independent fixture-based validation and compare SAS outputs. | Open |
| Which MCP commands expose parameterized SAS programs and outputs to GitHub Copilot? | Inspect installed schema and rehearse exact call chain; avoid imaginary tools. | Open |
| Does GitHub Copilot allow reliable inspect/approve/execute and follow-up drill-down? | Test Agent Mode in VS Code; prepare Claude Code / saved-output fallback. | Open |
| Can the actual approved Scene 1 program open in Viya Copilot? | Verify transfer/import, explanatory prompts and supported edit behavior. | Open |
| Does the percentage-contribution edit preserve all original variance and PVM metrics? | Execute fixture, regression and zero-total tests. | Open |
| Can Scene 3 ESM and no-input ARIMAX use a fair holdout? | Test actual-spend reconciliation to Scene 1, aligned cutoffs/horizon/metrics, origin-only predictor projections/scenarios and B–H comparisons to no-input ARIMAX before ESM. | Open |
| Can all Scene 3 individual, grouped and combined ARIMAX variants be configured and compared? | Verify installed Visual Forecasting model/pipeline configuration; record unsupported configurations explicitly. | Open |
| What does automatic input selection actually retain/display? | Verify variable roles, `Try to use`, Interactive Modeling and model output tables in the installed version with a forecasting colleague. | Open |
| Which optional steps must be cut if a live run is slow? | Rehearse to 15/10/8-minute demo scene limits. | Open |

## 3.9 Build-to-Story Traceability

| Customer need | Demonstrated evidence | Workstream |
|---|---|---|
| Investigate budget-to-actual variance (demo default) | SAS actual-minus-budget totals and category/drug contributions, supported by logs and checks | A |
| Distinguish price, volume, and mix | Explicit fixed-order decomposition using drug-level quantities/prices, with exact reconciliation and disclosed exception policy | A |
| Use GitHub Copilot alongside SAS | Verified MCP execution and guided, reviewed follow-up on SAS-produced evidence | A |
| Trust, understand and modify SAS code | Actual approved investigation program explained and safely enhanced or fallback labeled | B |
| Evaluate candidate forecast predictors | Independent ESM, no-input ARIMAX, controlled individual/grouped/comprehensive input models, held-out accuracy and verified retained inputs | C |
| Increase regional accessibility | Reusable validated routine, understandable code and visual inspection; no production interface claimed | A, B, C |

---

# 4. Sources and Change Control

**Customer source:** December 16, 2026, *KPWA - Discovery Session* original Teams transcript. Vic explicitly named forecast-to-actual and budget-to-actual work, outpatient price/volume/mix, deeper GPI-14/NDC investigation, uncertainty about membership and line-of-business predictors, and possible age/gender effects. His up-to-36-month statement describes the **forecast horizon**, not his historical-data length. The edited PDF is secondary to the actual transcript.

**Planning guidance:** SAS Presentation & Demo Playbook v0.2, particularly P1-P6, M2-M4, M9, H2, H4, and D1/D5/D10.

**Current decisions (December 17):** Scene 1 defaults to synthetic **drug-level budget-to-actual** PVM, validated by SAS and orchestrated primarily by GitHub Copilot over SAS MCP, using a **hybrid** of pretested complex routines and optional reviewed simple generated queries. A genuine drug-level forecast comparator needs separate validation and Jeff's approval. Scene 2 reuses the *actual investigation code* for explanation and one controlled enhancement. Scene 3 is a specified Visual Forecasting experiment comparing controlled external-input configurations **first to no-input ARIMAX, then to ESM**, with origin-only predictor projections/scenarios, pre-executed for an eight-minute walkthrough; actual installed capabilities remain to be verified. Claude Code builds and validates technical assets. Microsoft Copilot owns slides and notes. Other SAS AI portfolio items remain an overview only. Prepared material ends by minute 60; 30 minutes remain for discussion.

**Change control:** **`KP_RX_IMPLEMENTATION_PLAN.md` is the sole master plan** (not `KP_RX_IMPLEMENTATION_PLAN_REVISED.md`). Keep `KP_RX_DEMO_BUILD.md` and `KP_RX_README.md` consistent with it. Technical limitations discovered during implementation must be documented for Jeff's decision, not silently converted into claims or substituted demonstrations.
