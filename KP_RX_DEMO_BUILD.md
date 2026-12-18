# KP Pharmacy Finance Demo: Technical Build Specification

**Status:** Revised technical build instructions, December 17, 2026 (requirements, not completed assets)  
**Target demonstration:** January 6, 2027  
**Technical owner and final reviewer:** Jeff Hunter  
**Primary builder:** Claude Code using Jeff's available SAS Viya / SAS MCP environment  
**Primary live MCP client:** GitHub Copilot in VS Code Agent Mode, subject to connection and approval testing  
**Fallback MCP client:** Claude Code, subject to using verified tools  
**Master plan:** `KP_RX_IMPLEMENTATION_PLAN.md`  
**Project overview:** `KP_RX_README.md`

## 1. Outcome and boundaries

Build one reproducible **synthetic pharmacy finance scenario** and three connected demonstrations:

1. **Scene 1 (15 min) — Investigate spending differences.** GitHub Copilot guides total/category variance, fixed-order price-volume-mix decomposition, and GPI-14/NDC drill-down by invoking **validated, prepared SAS routines** through supported SAS MCP tools. Optional simple exploratory SAS query generation is permitted **after code review**, not as a replacement for the tested financial method.
2. **Scene 2 (10 min) — Understand and extend the investigation.** SAS Viya Copilot opens the **exact approved Scene 1 SAS program** (including relevant dependencies), explains the calculations and exception policy, and proposes a controlled, testable enhancement: category percentage contribution to total variance. Jeff approves and validates the edit.
3. **Scene 3 (8 min) — Test forecasting assumptions in Visual Forecasting.** In a separately prepared and pre-executed project, show the independent PROC ESM/Winters baseline, no-input ARIMAX control, grouped finance versus demographic predictors, held-out performance, and verified retained inputs. Preserve the full individual/grouped/combined experiment behind the live views; do not predetermine a winner.

The business distinction is essential: **price-volume-mix is retrospective financial attribution; model input selection is prospective predictive evaluation.** Do not claim one proves the other. This is a planned technical demo, not a KP production implementation, not a demonstrated autonomous agent, and not a regional self-service application.

Do **not** build or claim live KP Oracle/Databricks integration, KP PHI, SAS 9 migration, production-scale drug universe, or MCP/Viya Copilot creation of Visual Forecasting pipelines. Keep RAM, Agentic AI Accelerator, and AI Navigator to presentation-level awareness.

## 2. Ownership and execution rules

| Owner | Responsibilities |
|---|---|
| **Claude Code** | Inspect real SAS/MCP interfaces, write all synthetic-data, analysis, coordination, validation, and separate ESM reference programs; execute/debug where access permits; collect logs/results; build fallback runbook and test evidence. |
| **Jeff Hunter** | Approve finance assumptions, comparator definition, code and demonstrated claims, and live execution; handle UI-only setup/access when needed; final readiness decision. |
| **GitHub Copilot** | Preferred *live* conversational orchestrator: selects a supported tool path and parameters, retrieves SAS-computed evidence, supports follow-up and optionally drafts low-risk grouped SAS queries after approval. |
| **SAS Viya Copilot** | Embedded code explanation and optional tested edit, only where installed version actually supports it. |
| **Forecasting colleague / Jeff** | Verify Visual Forecasting model roles, selected predictor reporting, holdout, and product behavior. |
| **Microsoft Copilot / PowerPoint** | Presentation deck and speaker notes, outside this SAS asset build. |

Claude Code should implement and test the full SAS foundation rather than assign SAS code-writing to Jeff by default. First inspect available MCP tools, schemas, code submission, job status, logs, table retrieval, program/library access, security, and execution permissions; **document tool names discovered, never invent them**. Working Claude Code MCP connectivity does **not** establish GitHub Copilot compatibility or make an arbitrary SAS file a callable MCP tool. Verify the precise program invocation method and client approval workflow.

No execution of newly generated SAS code before Jeff's inspection/approval during the live scene. For prepared routines, show and explicitly approve which routine/parameters execute. A model may receive code, prompts, metadata, and returned result subsets; do not promise that *nothing* leaves SAS Viya. Verify approved data-flow and tool payloads.

## 3. Planned repository assets

These are **required build deliverables**, not files already created. Adapt paths only when actual repository layout requires it, and record changes.

| Asset | Role |
|---|---|
| `sas/generate_pharmacy_data.sas` | Reproducible synthetic canonical drug/period/scenario and monthly history tables. |
| `KP_RX_DATA_DICTIONARY.md` | Keys, units, synthetic budget definition, field definitions, scenario assumptions, derived tables, lineage and shared actual-spend inclusion rules. |
| `sas/calculate_variances.sas` | Parameterized total/category actual-minus-comparator dollars and percentages. |
| `sas/analyze_spending_drivers.sas` | Defined fixed-order price/volume/mix accounting, category/drug contributions, exception flags, reconciliation. |
| `sas/identify_drug_contributors.sas` | Parameterized category -> GPI-14 -> NDC ranking and drill-down. |
| `sas/run_spending_investigation.sas` | Saved, approved coordinator invoking verified routines and recording parameters, outputs and status. |
| `sas/validate_demo_data.sas` | Stable rerun/schema/key, aggregate and lineage checks. |
| `sas/validate_analysis.sas` | Independently checked fixtures/financial arithmetic, reconciliation and edge-case failure gating, including separate entrant/exit convention report. |
| `demo/results/pvm_exceptions.*` | Machine-readable, independently validated exception report with observed-versus-assigned price metadata, affected amounts, and non-decomposable records. |
| `sas/reference_esm_baseline.sas` | Independent Scene 3 ESM/Winters forecasting benchmark and shared evaluation window; not Scene 1 comparator. |
| `sas/validate_forecast_results.sas` | Independent Scene 3 alignment, holdout MAPE/MAE/bias, no-lookahead and forecast-availability tests. |
| `demo/prompts/` | Tested GitHub Copilot multi-step prompts and Viya Copilot explanation/edit prompts. |
| `demo/approved/` | Exact approved live SAS investigation program and dependencies plus version/hash and parameters. |
| `demo/results/` | SAS logs, actual SAS result tables, fixture expectations, validations, screenshots, and known-good recovery outputs. |
| `visual-forecasting/` | Pre-executed project/configurations, per-model metric table, selected-input evidence, predictor availability, logs and fallback screenshots. |
| `KP_RX_TEST_RESULTS.md`, `KP_RX_DEMO_RUNBOOK.md` | Executed results, limitations, live steps, fallback decision points, 15/10/8 minute timing. |

Never commit credentials, connection strings with secrets, PHI, or production KP records. If output is too large for Git, document where it resides and how to reproduce it.

## 4. Canonical synthetic data design

### 4.1 Generator requirements

Generate all synthetic data in SAS, with fixed random seeds where applicable, stable ordering, same dates and keys on reruns, and a documented version. Build two analytically distinct but traceable views:

- **Budget vs actual:** monthly rows per `month`, `category`, `gpi10`, `gpi14`, `ndc`, `scenario`, with dispensing `quantity`, `spend`, and `unit_price=spend/quantity` when quantity is positive. The default `scenario` is `actual` or **drug-level synthetic budget**, generated from documented budget quantity and price assumptions (not from an ESM forecast). Both sides use the same compatible drug units and matched periods. Calculate category/month aggregates by summation; spending must agree with quantity × unit price within documented currency rounding. Change to a true drug-level forecast only after separately validating aligned price/quantity forecasts, exact reconciliation and Jeff's approval.
- **Predictive forecasting history:** monthly *observed actual outpatient pharmacy spending* in dollars, proposed 60 historical months, **summed from the identical canonical drug-level actual records and inclusion rules used in Scene 1**. Include monthly membership counts, age composition (for example ages 0–17, 18–44, 45–64, 65+), gender composition, and line-of-business composition or meaningful segment-level series. All are candidate inputs—not presumed drivers. Define denominator, shares, excluded reference share, grain, variability, correlations and source lineage. Keep target, holdout, horizon and what future input information would be known at each forecast origin explicit. **The Scene 3 ESM forecast is not Scene 1's drug-level comparator.**

Generate a limited realistic drug hierarchy, seasonal trend/variability, a few explainable price, utilization and mix changes, and zero-quantity/new/discontinued-product test cases. Use synthetic amounts only; do not make claims about actual KP pricing or clinical decisions. GPI-10/GPI-14/NDC values are invented synthetic identifiers, not real pharmaceuticals. Define number of categories/products after computational testing, and include an intentional high-contributing category for a clear but not fabricated *result* (calculations must still derive it).

Historical **60 monthly observations** is a demo design assumption; Vic only confirmed his SAS forecast could look **up to 36 months forward**. Set configurable maximum forecast horizon 36 months and provisional 12-month displayed horizon for the separate forecasting scene. Propose a 12-month chronological holdout only if 48 months of training suffice; record exact cutoff and horizon and, when possible, rolling-origin sensitivity checks. Use only information known by each forecast origin or documented future predictor forecasts/scenarios—not realized future covariates. Never tune the synthetic generator to produce a preferred winner.

### 4.2 Comparator terminology and gating

**Default: budget-to-actual**, using a synthetic, documented drug-level budget matched to actual dispensing units, drugs and month. Label SAS tables, prompts, slides and results `budget`, not a forecast or an unspecified baseline. This avoids building an extra drug-level forecasting system solely for Scene 1. A **forecast-to-actual PVM** alternative may be substituted only if Claude Code builds matching drug-level forecast prices and quantities (or a documented exactly reconciled allocation), proves all aggregations, and Jeff explicitly approves the change. A total-only ESM forecast is not a decomposable PVM comparator and Scene 3 ESM must remain separate.

**Cross-scene actuals contract:** Scene 1 drug-level `actual` -> category actual -> monthly actual must equal the Scene 3 target for each overlapping month. Keep an automated per-month reconciliation showing count, scope, currency, inclusion/returns adjustments, rounding tolerance, matched/failed totals, and canonical source version. Fail the build when totals disagree. Share **actual spend definitions**, not the variance budget or contrived links between PVM effects and candidate future predictors.

### 4.3 Price-volume-mix method to implement and validate

For each **category** with compatible dispensing units and positive baseline and actual total quantity, let baseline `q0_i`, `p0_i`, actual `q1_i`, `p1_i`, `Q0=sum(q0_i)`, `Q1=sum(q1_i)`, `s0_i=q0_i/Q0`, `s1_i=q1_i/Q1`, and `P0=sum(s0_i*p0_i)` across its drugs. Using the fixed **volume -> mix -> price** order, calculate:

```text
volume_i = (Q1 - Q0) * s0_i * p0_i
mix_i    = Q1 * (s1_i - s0_i) * p0_i
price_i  = Q1 * s1_i * (p1_i - p0_i)

category_volume = sum_i(volume_i)
category_mix    = sum_i(mix_i)
category_price  = sum_i(price_i)
category_delta  = actual_category_spend - baseline_category_spend
                = category_volume + category_mix + category_price
report_total_component = sum_over_categories(category_component)
report_total_delta     = sum_over_categories(category_delta)
```

Each drug's three effects must sum to its `q1_i*p1_i - q0_i*p0_i`; components sum from drug to category to report total. **Do not** recompute the overall report using whole-population shares and then pretend the category components reconcile to that alternate definition: category-to-total aggregation uses the same category-specific decomposition throughout.

For entrants with absent baseline unit price set `p0_i=p1_i` *only as an explicitly flagged convention*; for exits with absent actual price set `p1_i=p0_i`, also flagged. This assigns their changes to quantity/share effects **without asserting a missing price was observed**. At `quantity=0`, that side's unit price cannot be observed. Produce a **separate exception/convention output** (`month`, category, GPI-14/NDC, baseline/actual quantity, observed-price flags, substituted-price flag/value, entrant/exit/zero-quantity reason code, affected spend and contributed delta), plus counts and amounts by exception type. Label convention values clearly in the drill-down and screenshot; never show them as observed prices. If either category `Q0` or `Q1` is zero, comparable units fail, a nonstructural price is missing, or any mandatory baseline is absent, mark PVM **non-decomposable** and show an exception; never silently classify an unexplained residual as mix or suppress excluded amounts. Positive/negative variances are supported. The decomposition is a **noncausal, order-dependent** accounting attribution, not a claim about clinical reasons.

Set a documented rounding policy: calculate at full precision, round on display, and reconcile within a stated small currency tolerance. Include an additional all-zero net-delta case for percentage-contribution testing. Separately validate comparator and actual totals against source records; reject duplicate drug/period/scenario keys.

### 4.4 Data acceptance

Run the generator twice and compare stable digests/row values, schema, counts, month range, unique keys, sum of quantity/spend, and drug/category/total lineage. Verify expected arithmetic independently in fixture-based tests covering pure price, pure volume, changed drug mix, simultaneous change, new and discontinued drug, zero total quantity, inconsistent units, missing prices and negative/zero net variance. Surface deliberate failure cases and ensure they block unsupported reporting.

## 5. Workstream A: GitHub Copilot + SAS MCP Server (15 minutes)

### 5.1 Technical build sequence

1. Inspect real SAS MCP tool names/schemas and exercise a low-risk program submission, result retrieval, log inspection, and actual program access; record authentication/permissions and response payload behavior. Do not assume arbitrary `.sas` programs are separate tools.
2. Create and execute the canonical SAS generator, dictionary, and financial analysis routines specified in Sections 3–4. Include simple, explicit parameters: analysis month, comparator name, category filter, ranking depth, and output location; validate input values and guard against arbitrary code/path injection.
3. Build coordinator `run_spending_investigation.sas` and fixture tests; independently calculate expected financial figures, enforce reconciliation, and capture real SAS log/status/output. Ensure the approved saved program captures the executed logic (not only a detached prompt).
4. Test supported MCP execution using Claude Code; configure and test GitHub Copilot Agent Mode separately. Rehearse the *actual* approval pause, library/path access, exact saved assets, and output interpretation.
5. Prepare a tiny approved category-summary query for optional live Copilot code generation after review; never ask the LLM to invent or silently alter the PVM algorithm.
6. Prepare known-good recovery scripts, tables, logs, screenshots, and a clearly labeled switch to the Claude Code MCP client or prepared output if needed.

### 5.2 Live conversational investigation (prompts to rehearse)

- **Start:** “Using our outpatient pharmacy data, compare actual spending with our **drug-level budget** for [month]. Use our approved SAS budget variance program. Show me the code before you run it and wait for my approval. Then show the total dollar and percent variance, the categories ranked by contribution, and whether the SAS checks passed.”
- **Follow-up (price, volume, mix and products in one call):** “For the category with the largest difference, run our approved price-volume-mix and drug contributors program. Show me the code before you run it. Then tell me in plain language how much came from volume, mix and price, the top three drugs by GPI-14 and the NDC products behind them, and whether the SAS checks passed.”
- **Optional simple generated query:** “Draft a reviewed SAS category summary for the selected month without changing the validated decomposition. Show all code and wait for approval before executing it.”

Decided 2026-12-18: the demo's message is that SAS works with agents and makes the analyst's job easier, so the price-volume-mix method and exception rules are not explained live. The SAS programs still enforce every rule in this section; they are kept for questions (Q&A backup in the prompts file).

The prompts name no MCP tool or file: `.github/copilot-instructions.md` maps “approved budget variance program” to `demo/approved/rx_budget_variance.sas`, “approved price-volume-mix and drug contributors program” to `rx_drug_contributors.sas`, and “approved price-volume-mix program” on its own to `rx_price_volume_mix.sas`. The exact presenter wording is in `demo/prompts/scene1_github_copilot_prompts.md`.

Execution flow: approve -> run on SAS -> inspect status/log -> retrieve computed tables **and separate PVM exceptions** -> check cross-scene actual-spend and PVM validation pass -> explain results with precise units and attribution boundaries -> save **exact approved SAS source, parameters and outputs** for Scene 2. If the SAS check fails, narrate the exception, not a fabricated answer.

### 5.3 Acceptance

- Actual installed MCP route works, or the tested fallback is clearly labeled; GitHub Copilot client success is not inferred from Claude Code success.
- Tested routines compute total/category variance, category/drug contribution and reconciled PVM on valid data; exception paths correctly refuse unsupported attribution.
- Independent fixture results agree with SAS outputs, logs show no unresolved errors, and the drug -> category -> report totals agree.
- The exact approved program is preserved and opens in Scene 2.
- Client approval and SAS calculation boundaries are visible; the live flow fits 15 minutes.

## 6. Workstream B: SAS Viya Copilot (10 minutes)

1. Verify a supported editor and Copilot explanation/edit functions. Show any manual handoff when opening the **actual saved Scene 1 investigation coordinator/analysis SAS code**. Keep the original and version metadata intact.
2. Ask: “Explain what this program does with the actual and baseline drug records, how it attributes volume, mix and price, and what happens with zero quantities, new or discontinued products, and failed reconciliations.” Validate the response against the documented SAS code.
3. Request a controlled change: add `category_pct_of_total_variance = 100 * category_dollar_variance / total_dollar_variance` to the category output **only when absolute total delta exceeds the documented tolerance**; otherwise set missing/not applicable. Explain that signed contributions can exceed 100% when categories offset one another. A code comment is optional, not a substitute for the analytical enhancement.
4. Inspect and approve the edit, run on a known-good fixture, and independently compare with preserved originals: unchanged dollar/PVM results; expected category percentages; shares summing to 100% for a nonzero total; correct zero-net case. Keep original and patched versions and demonstrate rollback.
5. If installed Viya Copilot does not reliably edit code, show only verified explanation and use a *manually prepared and tested* change with a transparent attribution. Do not claim it generated, executed or validated work it did not perform.

**Acceptance:** Same approved Scene 1 code and baseline; technically accurate explanation; tested observable enhancement (or clearly limited fallback); human review preserved, 10 minutes rehearsed.

## 7. Workstream C: SAS Visual Forecasting (8 minutes)

**Business question:** Does membership or line-of-business composition improve forecasts of monthly outpatient pharmacy *actual* spending, or do age and gender composition offer additional predictive information? The project must illustrate **how to test**, not claim an answer about KP from synthetic data.

### 7.1 Prepare reproducible forecasting inputs and controls

1. Use the *observed monthly actual-spend history* produced by the canonical generator; never use Scene 1's drug-level variance comparator as a forecasting baseline. Fix target in dollars, monthly date/segment grain, train/holdout cutoff, forecast horizon, unit consistency and source version. Start with 60 months of history, provisional 12-month held-out actuals and 12-month display horizon, subject to testing.
2. Execute `sas/reference_esm_baseline.sas` independently, with Winters if supported; save log, forecasts and computed MAPE, MAE and signed bias. Configure the corresponding ESM in Visual Forecasting if supported, recording any method differences.
3. Make numeric, monthly candidates: membership count, valid line-of-business shares (or separately modeled business-segment series), age-group shares, and gender shares. Omit one category of each complete composition so shares are not perfectly dependent; distinguish a fixed LOB label from genuinely changing business mix. Record variability, correlations, units and lineage. **For each evaluation forecast origin, generate and persist future input values from a documented, reproducible predictor-only forecast trained no later than that origin, or a prespecified scenario using origin-known assumptions.** Store origin, cutoff, input series, projected values, method, seed/version and uncertainty; use **identical origin-specific projections** for each configuration that includes a given predictor. Never feed realized holdout predictor values into a supposed ex-ante forecast. If a candidate cannot be encoded meaningfully, mark it not tested rather than forcing it into ARIMAX.

### 7.2 Controlled Visual Forecasting experiment

Configure and execute a separately prepared Visual Forecasting project. Include the following nine configurations where supported; keep the complete experiment even if the UI demo highlights only three:

| Model | Inputs | Purpose |
|---|---|---|
| A | Independent ESM/Winters; none | Vic's familiar historical-spend benchmark |
| A2 | ARIMAX; **no external predictors** | Same-family algorithm control |
| B | ARIMAX; membership | Membership alone |
| C | ARIMAX; LOB composition | Line-of-business alone |
| D | ARIMAX; age composition | Age alone |
| E | ARIMAX; gender composition | Gender alone |
| F | ARIMAX; membership + LOB | Traditional finance group |
| G | ARIMAX; age + gender | Demographic group |
| H | ARIMAX; all eligible candidates | Combined predictive value |

Verify whether installed Visual Forecasting supports generated ARIMAX models, the required restricted candidate sets, variable roles, `Try to use`, automatic input selection, and chosen model/pipeline comparison. *Allowed candidate* does not mean *retained input*: record actual selection behavior and compare the configured input sets. Inspect Interactive Modeling and outputs such as `OUTINDEP`, `OUTEST`, `OUTSELECT`, `OUTPARM` **only after verifying their exact contents**; do not assume `OUTPARM` is a selected-driver list. Preserve model settings, champion/candidate models, retained inputs by series if applicable, diagnostics, executed outputs and screenshots. Do not imply selection means causality or individual-variable incremental accuracy.

### 7.3 Evaluation and live evidence

- Hold training months, information cutoffs, later actual holdout, horizons, target definition, units and aggregation constant. Evaluate valid candidates against the **same withheld outcomes**; use MAPE only where actuals are nonzero, plus MAE (dollars) and signed bias. Record per-period errors, excluded rows and uncertainty; prefer repeated rolling origins where feasible. **For B–H report differences from no-input ARIMAX (A2) before comparisons to ESM (A)**, because ARIMAX-vs-ESM alone does not identify the gain from predictors. If baselines cannot align, do not rank them as equivalent.
- The data generator must not encode a predetermined ARIMAX or demographic winner. Use reproducible, documented synthetic relationships, acknowledge correlation/collinearity, do not tune after seeing results, and report degraded or unchanged accuracy accurately. Freeze variable selection and model tuning within each training window, before viewing its subsequent holdout outcomes. If any required future-input forecasts cannot be generated from origin-available data, mark the configuration **unsupported or conditional scenario**, not a comparable real-time accuracy result; withheld realized membership/demographics and their later revisions are leakage.
- Produce a per-configuration comparison table with eligible predictor set, model type, held-out MAPE/MAE/bias, **B–H vs A2 delta**, selected inputs (or not available), forecast origin/cutoff, **versioned future-input projections or scenarios**, and comparability status. Capture the actual screens/tables proving any winner or retained-input claim.
- Rehearse **pre-executed 8-minute flow**: 2 minutes ESM baseline and target; 2 minutes Visual Forecasting pipeline/ARIMAX candidate sets; 2 minutes held-out accuracy contrasts; 1 minute inspected retained inputs; 1 minute limits and reusable visual workflow. Visually emphasize historical-only, finance (F), and demographics (G), keeping A2, individual B–E and H ready for drill-down. Do not wait for multiple pipelines to execute live. Keep a clearly labeled screenshot/results fallback.

### 7.4 Acceptance and fallback gates

The project must be traceable to canonical source and independent ESM actual-spending baseline; the A2 ARIMAX control must be present or its absence clearly disclosed; all eligible input configurations must have executed, or be specifically marked unsupported/not comparable. A defensible accuracy comparison requires same-period evaluated actuals and leakage-free candidate availability. Retained-input screens and selection settings must be tested in **this installed release** and not narrated as verified before testing. No improvement, model failure, or unavailable drivers are valid reportable outcomes—not reasons to change the data. The prepared project is not produced through MCP/Viya Copilot, and the scene does not establish a causal spending driver or production forecast for KP.

## 8. End-to-end validation, evidence, and readiness

| Check | Evidence Claude Code must produce |
|---|---|
| Synthetic reproducibility | Two runs, matching digests, schema, counts, periods, identifiers and totals. |
| Comparator and actual | Documented synthetic drug-level **budget** -> actual and reconciled category/month totals, including a **per-overlap-month equality check against Scene 3 actual-spend target**. |
| Price/volume/mix | Fixed-order calculations, independent fixture expected values, full-precision category+drug+report reconciliation. |
| Edge cases | Pass/fail tests for new/exited products, zeros, missing/invalid prices, inconsistent units, ties and no-net-variance, plus **separate observed-vs-convention price exception table with counts and affected dollars**. |
| MCP and human control | Actual supported invocation record, parameters, prompt, reviewed code, approval pause, status and SAS log. |
| Scene 1 -> 2 handoff | Identical saved approved source/dependencies/parameters and replayable results; validation after edit. |
| Scene 3 predictor experiment | Independent ESM + no-input ARIMAX control; nine configurations or explicitly logged limitations; same holdout/horizon; MAPE/MAE/bias and **B–H vs A2**; origin-only reproducible future predictor values/scenarios; retained-input evidence and no leakage. |
| Rehearsal | 15/10/8-minute scenes plus intro/bridge/overview end prepared content by 60 minutes, retaining 30 minutes. |

Track test date, environment/version, actual results, known failures, fixes, and outstanding verification in `KP_RX_TEST_RESULTS.md`. Treat no results as passing until executed and independently checked. Rehearse fallback selection points in `KP_RX_DEMO_RUNBOOK.md`; do not present saved or precomputed findings as live runs.

## 9. Open decisions and technical verification

| Question | Responsible action |
|---|---|
| What exactly is the decomposable baseline? | **Budget-to-actual is selected by default.** Claude Code documents drug-level budget construction and checks; Jeff approves finance assumptions. Forecast-to-actual requires a separately verified drug-level forecast and explicit change approval. |
| Which drug/unit hierarchy and entrant/exit conventions are appropriate? | Claude Code tests, produces separate exception table with assigned vs observed prices; Jeff reviews finance meaning. |
| How will actual MCP tools execute saved SAS routines and return results? | Claude Code discovers and tests; GitHub Copilot connection is separately rehearsed. |
| Is explicit review/approval reliably enforceable in the GitHub Copilot client? | Jeff/Claude Code rehearse actual UI and tool behavior. |
| Which Viya Copilot explanation/edit behaviors work? | Jeff/Claude Code test, avoid unverified automation claims. |
| Can Visual Forecasting configure generated ARIMAX variants and input selection as specified? | Claude Code tests installed release with forecasting colleague; record any unsupported variant. |
| Where can model/series retained inputs be seen, and what does `Try to use` actually do? | Verify UI and actual output tables; do not assume selected-variable reports. |
| Can Visual Forecasting, no-input ARIMAX, and independent ESM share a fair holdout and output metric without future-predictor leakage? | Claude Code validates common actuals/horizon, origin-only forecast/scenario generation, and B–H vs A2 first; Jeff reviews. |

## 10. Builder execution order

1. Inspect the real SAS MCP and Viya environment, permitted data paths, logging and client behavior.
2. Create canonical generator/dictionary and comparator/actual fixtures; define baseline and units.
3. Implement and independently test total variance, fixed-order category/drug PVM, ranked drill-down, coordinator and exception handling.
4. Rehearse Claude Code MCP and then GitHub Copilot Agent Mode with explicit approval, logs, saved results and fallback.
5. Save exact approved Scene 1 SAS code; verify Viya Copilot explanation, controlled enhancement, and regression tests.
6. Build/test independent ESM and no-input ARIMAX controls, eligible individual/grouped predictor variants and retained-input evidence; prepare the pre-executed eight-minute Visual Forecasting sequence and fallback.
7. Record test evidence, prepare runbook/static fallback, rehearse complete customer flow with Jeff.

If a technical limitation would change the agreed scope, propose it against **`KP_RX_IMPLEMENTATION_PLAN.md`** and obtain Jeff's decision; do not silently switch the live business story.
