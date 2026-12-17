# KP Pharmacy Finance: SAS Viya AI Demonstration

**Status:** Revised planning overview — December 17, 2026  
**Customer:** Kaiser Permanente, National/KPWA Pharmacy Finance  
**Discovery:** December 16, 2026  
**Demo:** January 6, 2027  
**Format:** Up to 60 minutes prepared content and demos; preserve 30 minutes for discussion and next steps  
**Owner:** Jeff Hunter, SAS

## Purpose

Demonstrate how SAS Viya can support Victor Bloomfield's outpatient pharmacy finance questions with **auditable spending-variance analysis**, **AI-assisted review of the actual SAS code**, and a **separate investigation of forecasting predictors**. This is a proposed technical demonstration using reproducible synthetic data, not a KP production build or proof of productivity gains.

## One synthetic scenario, three scenes

1. **Scene 1: What drove spending differences? (GitHub Copilot + SAS MCP Server; 15 min)** — Using prepared, **Claude Code-built and validated SAS programs**, GitHub Copilot guides total **synthetic drug-level budget-to-actual** variance, category contributions, fixed-order price-volume-mix arithmetic, and selected GPI-14/NDC drug investigation. SAS executes the calculations, reconciles totals and produces logs; Jeff reviews code and approves execution. Copilot can optionally generate a simple exploratory query after review, but is not asked to invent the complex financial method live.
2. **Scene 2: Can another analyst understand and extend it? (SAS Viya Copilot; 10 min)** — Open the **same approved Scene 1 investigation SAS program**, explain its financial logic and exception handling, then request a small checked improvement: add category percentage contribution to the total variance. Review the proposed edit, test against saved original results, and show rollback; label manual fallback honestly if Viya Copilot editing is unsupported.
3. **Scene 3: Which variables help predict future spending? (SAS Visual Forecasting; 8 min)** — A **separately prepared, pre-executed project** uses the canonical actual history to compare an independent PROC ESM/Winters baseline, a no-input ARIMAX control, finance predictors (membership and line-of-business composition), demographic predictors (age and gender composition), each individual variable, and all candidates. Show actual common-holdout MAPE/MAE/bias and inspect verified retained inputs; no result or winner is predetermined. Live emphasis is baseline vs finance vs demographics, with the other tests available for drill-down.

**Distinction and default:** Retrospective price/volume/mix accounting is different from testing predictors of future spending. **Scene 1 uses an explicitly synthetic drug-level budget and matching actual quantities/prices by default.** A drug-level forecast comparator would require separate construction, reconciliation and Jeff's approval. A total-only ESM forecast is not decomposable by price/volume/mix. **Scene 3 uses monthly actual spending summed from the same canonical actual records**; overlapping-month actual totals, grain and inclusion rules must reconcile to Scene 1. The independent ESM benchmark is not created in Scene 1, and the Visual Forecasting project is not built by MCP or Viya Copilot. Do not force artificial correlations between Scene 1 PVM and Scene 3 demographic inputs.

## Customer context

Vic described recurring forecast-to-actual and budget-to-actual investigation and specifically wanted outpatient **price, volume and mix** explanations, with better insight at **GPI-14/NDC** detail. His existing PROC ESM/Winters workflow provides useful forecasts; he questioned whether **membership and line of business** are predictive and suggested **age or gender** as candidate inputs to test. These are hypotheses, not predetermined results. He wants to inspect AI-generated SAS code before trusting it, while longer-term regional analyst access remains an opportunity rather than a current deliverable.

Vic referenced projecting forecasts **up to 36 months ahead**; that is **not** a statement about historical data length. The provisional design proposes 60 months of synthetic actual history, an optional 12-month displayed forecasting horizon, and a separate chronologically held-out test period. Real SAS logs, checked arithmetic and model outputs—not Copilot's guesses—support claims.

## Implementation roles and boundaries

| Area | Responsible owner/tool |
|---|---|
| Master requirements and customer-facing narrative | `KP_RX_IMPLEMENTATION_PLAN.md` |
| Technical SAS programs, synthetic generator, validation, fallbacks | Claude Code |
| Actual calculations | SAS Viya through verified supported SAS/MCP execution |
| Preferred live external AI client | GitHub Copilot in VS Code Agent Mode **pending integration/approval testing** |
| Backup MCP client | Claude Code, if verified against same programs |
| Embedded code explanation/edit | SAS Viya Copilot, only supported behaviors confirmed |
| Visual predictor investigation | Separately prepared SAS Visual Forecasting project |
| Presentation slides and speaker notes | Microsoft Copilot / PowerPoint |
| Final review, finance assumptions, code approval | Jeff Hunter |

## Build and trust principles

- Generate all data reproducibly in **SAS** from one documented canonical source; use synthetic records only, no KP production data, protected health information, or committed credentials.
- Claude Code must implement and independently validate `generate_pharmacy_data.sas`, `calculate_variances.sas`, `analyze_spending_drivers.sas`, `identify_drug_contributors.sas`, `validate_analysis.sas`, and the coordinating investigation program. It should test actual SAS logs, exact total/category/drug reconciliation, price-volume-mix arithmetic, new/exited products, missing/zero values, and rerun determinism.
- Define price-volume-mix with a fixed order and a **separate exception report**: flag entering/exiting drugs, absent/zero quantities, **observed versus conventionally assigned missing prices**, affected dollars and non-decomposable records. Never present substituted prices as observed or call a residual “mix”. This is not causal attribution.
- Preserve the **exact approved Scene 1 SAS investigation program and parameters** for Scene 2, and compare outputs before/after the controlled change.
- Verify the actual MCP invocation mechanism and GitHub Copilot approval flow. MCP connection alone does not mean every SAS program is an exposed tool; assistant clients may see returned data and metadata.
- Keep an **independent ESM baseline and same-family no-input ARIMAX control for Scene 3** using reconciled monthly outpatient actual history. Run all nine eligible configurations with common training cutoffs, holdouts and horizons; compare input-enabled ARIMAX **first to no-input ARIMAX**, then to ESM as a separate benchmark. Report MAPE/MAE/bias and no-improvement outcomes; never treat selected inputs as causal or extrapolate synthetic findings to KP operations.
- Define membership counts, numerically meaningful line-of-business mix, age composition and gender composition at the correct monthly grain; exclude redundant reference shares. At **each forecast origin**, freeze the information cutoff and generate documented, reproducible future predictor forecasts/scenarios using **only information then available**; use those same projected inputs across comparable model configurations, never realized future demographics or membership. Label conditional scenarios and unsupported comparisons. Verify generated ARIMAX, `Try to use`/selection behavior and retained-input reporting in the installed Visual Forecasting version before claiming any result. Preserve screenshots and a prepared fallback.
- Test both live and prepared fallback; label saved results as prepared, not live. Preserve the 30-minute discussion slot.

## Project documents

- **`KP_RX_IMPLEMENTATION_PLAN.md`** — **Authoritative master plan**: customer context, demonstration story, run of show, business and technical acceptance, open decisions.
- **`KP_RX_DEMO_BUILD.md`** — Detailed Claude Code technical build requirements: SAS assets, data grains, price-volume-mix method, test cases, MCP workflow, Scene 2 handoff and fallback.
- **`KP_RX_CLAUDE.md`** — Optional future Claude Code working instructions, *not yet created by this documentation revision*.

If testing reveals a scope or capability change, reconcile it with the master plan and Jeff's decision before changing the demo narrative. Scene 3's controlled predictor-comparison design is specified; implementation details, supported ARIMAX/input-selection screens, and actual results remain to be verified in the installed environment.
