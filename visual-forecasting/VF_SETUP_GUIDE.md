# Scene 3: SAS Visual Forecasting Setup Guide

**Status:** The data, the reference results and the scoring program are ready and tested. **The Visual Forecasting (VF) project has NOT been created.** No MCP tool can create one, and this build did not use the VF UI. Every UI step below is a **plan to verify in the installed release**. Menu names come from general VF knowledge and may differ. Record what you actually see.

---

## 1. What is ready

| Asset | Where | Tested |
|---|---|---|
| VF input table, origin 48 | `CASUSER.KPRX_S3_VF_INPUT_O48.sashdat`, saved in Jeff's personal caslib (not loaded, not promoted); compute copy `KPRX.S3_VF_INPUT_O48` | built and checked by `validate_forecast_results.sas` |
| Code reference results for all 9 configurations, 4 origins | `demo/results/s3_comparison.csv`, `s3_metrics.csv`, `s3_model_log.csv` | yes |
| Scorer for VF exports on the same holdout | `visual-forecasting/score_vf_export.sas` | yes, with a stand-in export |

### Input table layout (60 rows, Dec 2021 to Nov 2026)

| Column | Role in VF | Notes |
|---|---|---|
| `month` | Time ID, monthly | |
| `y` | Dependent | Actual spend to Nov 2025; **missing Dec 2025 to Nov 2026** |
| `members` | Independent | observed to Nov 2025, **projected** after |
| `share_lob_medicare`, `share_lob_medicaid`, `share_lob_exchange` | Independent | Commercial omitted (reference) |
| `share_age_0_17`, `share_age_45_64`, `share_age_65p` | Independent | 18-44 omitted (reference) |
| `share_female` | Independent | male omitted (reference); very little variation |
| `input_source`, `month_key`, `month_index` | not used | `input_source` = OBSERVED / PROJECTED |

**Why `y` is blank after Nov 2025:** this keeps the holdout untouched and makes VF use the **projected** predictors that would have been known in Nov 2025. Do **not** build the project on `RX_MONTHLY_HISTORY` and use VF's own holdout setting. VF would then score the holdout with the *realized* future membership and demographics, which is leakage.

## 2. Load the table (Jeff)

In SAS Studio:

```sas
cas mysess;
proc casutil;
  load casdata="KPRX_S3_VF_INPUT_O48.sashdat" incaslib="casuser"
       outcaslib="casuser" casout="KPRX_S3_VF_INPUT_O48" promote;
quit;
```

`promote` makes the table visible to Model Studio. It stays in your personal CASUSER caslib, which is not a shared caslib.

## 3. Build the project (to verify in the UI)

1. Model Studio → **New project** → type **Forecasting**. Data: `CASUSER.KPRX_S3_VF_INPUT_O48`.
2. **Data tab:** set `month` as Time (interval month); `y` as Dependent; the eight predictors as **Independent**. *Verify:* the setting for how system-generated models use each independent variable (possibly called "Try to use", "Force" or "Do not use"), and whether it is a **project-level** setting.
3. **Forecast horizon:** 12. *Verify* that VF starts the forecast at Dec 2025 (after the last non-missing `y`) and reads the projected predictor values for Dec 2025 to Nov 2026.
4. **Pipelines**, one per configuration where the release allows it:

| Pipeline | Model family | Independent variables used |
|---|---|---|
| A | ESM (Winters if selectable) | none |
| A2 | ARIMAX / auto-forecasting restricted to ARIMA, no inputs | none |
| B | ARIMAX | members |
| C | ARIMAX | LOB shares (3) |
| D | ARIMAX | age shares (3) |
| E | ARIMAX | share_female |
| F | ARIMAX | members + LOB (4) |
| G | ARIMAX | age + female (4) |
| H | ARIMAX | all 8 |

**Likely limitation (unverified, about 70% confidence):** if independent-variable usage is set at **project** level, one project cannot give pipelines different input sets. Workable options are:
- **(a)** eight small projects, one per input set, with A built once
- **(b)** a SAS Code node per pipeline, if the release has one
- **(c)** Interactive Modeling, to fix inputs per model

Record which option you used. If a configuration cannot be built, mark it "not tested in VF" and keep the code reference result clearly labelled.

5. **Run** all pipelines. Capture screenshots of the pipeline comparison, the champion model, and the model details showing **which inputs were kept**, for example the Interactive Modeling model view or the parameter-estimates output. *Verify* which output (OUTEST, OUTSELECT, OUTPARM, OUTINDEP or another) actually lists kept inputs **before** presenting it as the kept-input list.

## 4. Score VF results on the same holdout

For each pipeline, export or save its forecast output (month and predicted value) to a CAS or compute table. Then:

```sas
%let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-foreacsting/sas;
%include "&kprx_src/kp_rx_setup.sas";
%include "/mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-foreacsting/visual-forecasting/score_vf_export.sas";
libname casuser cas caslib=casuser;
%kprx_score_vf(table=casuser.<vf_output_table>, config=B, variant=VF, time_var=month, pred_var=PREDICT)
```

Results append to `KPRX.S3_VF_METRICS`. The scorer refuses any export that lacks all 12 holdout months.

## 5. Reference numbers to expect (code run, not VF)

From `demo/results/s3_comparison.csv`, primary origin (train to Nov 2025, holdout Dec 2025 to Nov 2026):

| | A ESM | A2 | B | C | D | E | F | G | H |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| MAPE % (forced inputs) | 2.671 | 2.618 | 2.445 | 3.308 | 3.078 | 2.527 | 2.225 ⚠ | 2.974 | 2.942 |
| Average over 4 origins | **2.452** | 2.982 | 3.003 | 3.890 | 4.360 | 2.777 | 3.397 | 3.922 | 5.448 ⚠ |

⚠ = a convergence warning at one origin. VF numbers will differ because it identifies its own models. That is expected and should be reported, not tuned away.

## 6. Eight-minute live flow (pre-executed project only)

| Minutes | Show |
|---|---|
| 2 | Target, time ID, holdout and the ESM (A) baseline |
| 2 | The pipelines and input sets; point out the A2 control |
| 2 | Holdout errors: **B-H against A2 first**, then against A |
| 1 | Kept inputs for the champion (only the screen verified in step 3.5) |
| 1 | Limits: synthetic data, one holdout, collinear inputs, projected predictors, no causal claim |

**Fallback:** show `demo/results/s3_comparison.csv` and say: "This is a SAS code reference run of the same design, not the Visual Forecasting project."
