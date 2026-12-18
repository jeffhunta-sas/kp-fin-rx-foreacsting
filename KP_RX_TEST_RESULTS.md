# KP Pharmacy Finance Demo: Test Results

**Test date:** December 17, 2026
**Tester:** Claude Code, running SAS through the SAS MCP Server connection that Claude Code uses (server name `jehunt-06`)
**Environment:** SAS Viya 4, `SYSVLONG=V.04.00M0P070626`, Linux compute server. Licensed: SAS/ETS, SAS High-Performance Forecasting, SAS Visual Forecasting procedures.
**Code version tested:** branch `claude/kp-rx-build`. Tests were first run at commit `156ccd0`. The final full build, after the approved-version check was added, ran at commit `98c8a6fbf036abbf2c1b7c8ab3f06e9b8d697a34`. Every test ran by `%include`-ing the files from that commit's GitHub raw URL, so the code that ran is the committed code. All numbers below are identical at both commits.
**Data version:** `KPRX-SYN-1.0.0` (synthetic) for sections 1-8. On December 18, 2026 the data moved to `KPRX-SYN-1.1.1` (two GLP-1 NDC packages added) and the full build was re-run: see section 10. Scene 3 results are byte-identical to 1.0.0; Scene 1 differs only as section 10 lists.

> **Reading this file:** "Verified" means SAS actually executed it here and the check passed. "Prepared, not tested" means the asset exists but nobody has run it in the target tool yet. Nothing in the second group should be described as working.

---

## 1. Summary

| Area | Result | Evidence |
|---|---|---|
| Full rebuild from an empty library (`run_full_build.sas`) | **PASS**, all 6 stages | `demo/results/build_status.csv` |
| Approved-version check (`validate_version_check.sas`) | **7 / 7 PASS** | section 4.1 |
| Data acceptance (`validate_demo_data.sas`) | **17 / 17 PASS** | `demo/results/validation_data.csv` |
| Scene 1 financial tests (`validate_analysis.sas`) | **152 / 152 PASS** | `demo/results/validation_analysis.csv` |
| Scene 1 approved investigation, Nov 2026 vs budget | **Gate PASS**, 17 / 17 checks | `demo/results/inv_checks.csv` |
| Scene 1 live calls through MCP (steps 1-3 + optional query) | **Ran in fresh sessions through Claude Code's MCP connection** | section 4 |
| Scene 2 enhancement regression (`validate_scene2_enhancement.sas`) | **14 / 14 PASS** | `demo/results/validation_scene2.csv` |
| Scene 3 forecast tests (`validate_forecast_results.sas`) | **9 / 9 PASS** | `demo/results/validation_forecast.csv` |
| Scene 3 code reference experiment (ESM + 15 ARIMAX variants × 4 origins) | **Ran.** 2 of 60 ARIMAX runs had convergence warnings | `demo/results/s3_comparison.csv`, `s3_model_log.csv` |
| GitHub Copilot as MCP client | **Not tested**: needs Jeff in VS Code | section 5 |
| SAS Viya Copilot | **Not tested**: needs Jeff in SAS Studio | section 6 |
| SAS Visual Forecasting project | **Not created**: needs the VF UI | section 7 |

The log of a full build contains exactly five expected `ERROR:` lines, all from deliberate failure tests:
- two read "investigation gate FAIL", from fixture cases 8 and 11 in `validate_analysis.sas`
- three read "Approved version NOT confirmed" or "investigation refused", from the changed-code and missing-list cases in `validate_version_check.sas`

 It also has four `WARNING:` lines, all about ARIMA convergence (section 7.3). There are no other errors or warnings.

---

## 2. Synthetic data

| Test | Expected | Observed | Result |
|---|---|---|---|
| Rerun determinism, `RX_DRUG_MONTH` MD5 digest (two fresh runs + stored copy) | identical | `ACD6E9170A9785016A4E62C3A5E90A2A` ×3 | PASS |
| PROC COMPARE rerun vs rerun, rerun vs stored | SYSINFO 0 0 | 0 0 | PASS |
| `RX_MEMBER_MONTH` / `RX_MONTHLY_HISTORY` digests | identical | `8E9998…F731` / `FD36DE…03A7A4` | PASS |
| Duplicate scenario × month × NDC keys | 0 | 0 | PASS |
| Actual months / budget months | 60 (2021-12 to 2026-11) / 12 (2026-01 to 2026-12) | same | PASS |
| Spend = quantity × unit price (quantity > 0) | 0 violations | 0 | PASS |
| Zero-quantity rows have spend 0 and missing price | 0 violations | 0 | PASS |
| One dispensing unit per category | 0 violations | 0 | PASS |
| Synthetic identifiers only (`00…` GPI, `00000` labeler) | 0 violations | 0 | PASS |
| Budget products = products dispensed Dec 2025 (no hindsight) | 0 extra | 0 | PASS |
| Shares add to 1 | 0 violations | 0 | PASS |
| **Scene 1 drug rows = category sums = Scene 3 target, every month** | 60 PASS | 60 PASS (max gap 0.000) | PASS |

## 3. Scene 1: price-volume-mix and drill-down

### 3.1 Actual result for November 2026, actual vs synthetic budget

| | Budget | Actual | Difference |
|---|---:|---:|---:|
| **Total** | $45,477,556.64 | $46,421,890.44 | **+$944,333.80 (+2.08%)** |

| Rank | Category | Difference | Volume | Mix | Price |
|---:|---|---:|---:|---:|---:|
| 1 | GLP1 | +$3,416,439.29 | +$2,976,946.14 | −$41,088.16 | +$480,581.30 |
| 2 | ONCO | −$1,966,263.58 | −$2,466,401.25 | +$530,390.59 | −$30,252.92 |
| 3 | IMMU | −$780,149.27 | +$202,987.65 | −$973,524.77 | −$9,612.15 |
| 4 | CARD | +$526,282.33 | +$92,035.97 | +$87,186.00 | +$347,060.36 |
| 5 | INSUL | −$332,680.05 | +$62,692.74 | +$5,331.97 | −$400,704.76 |
| 6 | RESP | +$108,977.08 | +$211,339.29 | −$94,272.77 | −$8,089.44 |
| 7 | BEHV | −$28,272.00 | +$13,191.43 | −$57,037.46 | +$15,574.03 |
| | **Report total** (sum of categories) | **+$944,333.80** | **+$1,092,791.97** | **−$543,014.60** | **+$394,556.43** |

All 7 categories were decomposable. Volume + mix + price equals the difference at drug, category and total level; the largest gap is below 0.000001 dollars.

**PVM exceptions (separate report, `demo/results/pvm_exceptions.csv`):**

| Reason | Product | Assigned price (NOT observed) | Affected spend | Contribution |
|---|---|---:|---:|---:|
| ENTRANT_NO_BASELINE | Syn GLP-1 Agent E pen | budget side := $1,150.8250 | $420,051.11 | +$420,051.11 (all mix) |
| EXIT_NO_ACTUAL | Syn Oral Oncology Agent C | actual side := $14,442.7160 | $1,242,073.58 | −$1,242,073.58 |
| ZERO_QTY_ACTUAL | Syn Oral Oncology Agent D | actual side := $12,752.0694 | $675,859.68 | −$675,859.68 |

Top GLP-1 contributors by NDC: Agent A pen +$2,325,678.09; Agent B pen +$781,441.70; Agent E pen (new) +$420,051.11; Agent D daily −$118,362.00; Agent C oral +$7,630.39.

### 3.2 Independent fixture tests (expected values calculated by hand)

| Case | Scenario | Expected (category) | Result |
|---|---|---|---|
| 1 | Pure price | Δ 200 = V 0 + M 0 + P 200 | PASS |
| 2 | Pure volume | Δ 400 = V 400 | PASS |
| 3 | Pure mix | Δ 500 = M 500 | PASS |
| 4 | Combined | Δ 670 = V 266.667 + M 233.333 + P 170; drug A −10, drug B +680 | PASS |
| 5 | Entrant and exit | Δ 500 = M 500; entrant p0 assigned 40, exit p1 assigned 30, both flagged | PASS |
| 6 | Zero actual total quantity | category NON_DECOMPOSABLE (ZERO_ACTUAL_QTY), Δ −1,000 disclosed; other category decomposed; run PASS_WITH_EXCEPTIONS | PASS |
| 7 | Mixed dispensing units | NON_DECOMPOSABLE (UNIT_INCONSISTENT); run PASS_WITH_EXCEPTIONS | PASS |
| 8 | Missing actual price | MISSING_PRICE, difference unknown, **run FAIL** | PASS |
| 9 | Negative net variance | Δ −300 = V −133.333 + M −66.667 + P −100 | PASS |
| 10 | Zero net variance with a zero-quantity actual row | categories +500 and −500, total 0; zero-quantity product's price assigned and flagged | PASS |
| 11 | Duplicate keys | **run FAIL** | PASS |
| 12 | Tied contributions | A ranked 1, B ranked 2 and flagged as a tie | PASS |

**Independent closed form:** For every month Jan to Nov 2026 (11 months), a separate PROC SQL formula reproduces the routine's category volume, mix, price and difference. The formula is volume = Q1·P0 − S0, mix = Σq1·p0 − Q1·P0, price = S1 − Σq1·p0. The variance routine agrees with it too, with max gap ≤ 0.005: **11 / 11 PASS**.

**Failure gating through the coordinator:** case 4 → gate PASS. Cases 8 and 11 → gate **FAIL**, and the coordinator prints only the failed checks, with no interpretation tables: **3 / 3 PASS**.

## 4. Scene 1 MCP execution (Claude Code client)

**Mechanism verified:** the MCP tool `execute_sas_code` receives a short SAS program. That program sets `kprx_src` to the folder holding the approved programs, `%include`s `kp_rx_setup.sas`, loads the coordinator with `%kprx_include`, and calls `%kprx_run_investigation(...)`. Output comes back as the SAS log plus the listing.

**Change on Dec 17, at Jeff's request:** the live call files now load the programs from the **Viya project folder** (`@repos/kp-fin-rx-forecasting/sas`) instead of a GitHub link, which is simpler to explain to the audience. The steps in the table below were tested earlier the same day with the programs loaded from a pinned GitHub commit; the programs themselves did not change. **The `@repos` path has not been tested yet.** It needs Jeff to pull the branch in SAS Studio first. Loading the same programs from a server folder was tested (section 4.1 and the Scene 2 folder test).

Individual `.sas` files are **not** separate MCP tools. Only the server's generic tools exist.

| Live step | File | Run in a fresh session | Result |
|---|---|---|---|
| 1. Total and category variance | `demo/approved/scene1_step1_variance.sas` | yes | Gate PASS; GLP1 ranked first |
| 2. Price-volume-mix | `demo/approved/scene1_step2_pvm.sas` | yes | Gate PASS; 14 checks PASS |
| 3. GPI-14/NDC contributors (category GLP1) | `demo/approved/scene1_step3_contributors.sas` | yes | Gate PASS; 17 checks PASS |
| Optional reviewed exploratory query | `demo/approved/scene1_optional_category_summary.sas` | yes | Category differences equal the validated routine to $0.000000 |

**Renamed Dec 18:** these files are now `rx_budget_variance.sas`, `rx_price_volume_mix.sas`, `rx_drug_contributors.sas` and `rx_category_summary_reference.sas`. Only the names and the first comment line changed; the rows above record the tests under the old names.

**Label-only change, Dec 18 (approved version v1.1, data 1.1.2):** "synthetic" was removed from output titles, column labels, drug labels (the "Syn" prefix), the data version string (`KPRX-1.1.2`), the validation check name (`reserved_identifiers`) and on-screen header comments. New digests were computed in SAS from commit `2b2a259`. The full build from commit `cf9af49` passed all 6 stages with SYSCC 0 (5 deliberate ERROR lines and 4 ARIMAX warnings, as expected). All 19 result exports in `demo/results/` are identical to the 1.1.1 build except for label text and the build timestamps. **Not yet run from the Viya clone:** that needs a pull in SAS Studio first.

**MCP tools seen in this session:** `execute_sas_code`, `submit_batch_job`, `get_job_status`, `get_job_log`, `cancel_job`, `list_jobs`, `reset_compute_session`, `query_data`, `list_compute_contexts`, `list_compute_libraries`, `list_compute_tables`, `get_compute_table_data`, `list_cas_servers`, `list_caslibs`, `list_castables`, `get_castable_info`, `get_castable_columns`, `get_castable_data`, `list_files`, `upload_file`, `download_file`, `find_folder`, `promote_table_to_memory`, `upload_data`, `upload_inline_data`, `score_data`, and others for reports, models, decisions and the catalog.

### 4.1 Approved-version check

When the coordinator is loaded, `%kprx_verify_approved` compares the five Scene 1 programs with `demo/approved/approved_versions.txt`. The comparison is a chained MD5 of the file text, ignoring carriage returns and leading or trailing blanks. If anything differs, the investigation refuses to run. `validate_version_check.sas` copies the programs to a temporary folder and tests:

| Test | Expected | Observed | Result |
|---|---|---|---|
| Unchanged copy | CONFIRMED | CONFIRMED | PASS |
| Coordinator loaded from that folder copy runs step=ALL | gate PASS | PASS | PASS |
| Same code with Windows line endings and extra indentation | CONFIRMED | CONFIRMED | PASS |
| One added statement in `analyze_spending_drivers.sas` | NOT_CONFIRMED | NOT_CONFIRMED | PASS |
| …and the investigation refuses to run (no output tables) | FAIL 0 | FAIL 0 | PASS |
| Approved list missing | NOT_CONFIRMED | NOT_CONFIRMED | PASS |
| Original location after the tests | CONFIRMED | CONFIRMED | PASS |

Every output page of a confirmed run carries the title `Approved code version: KPRX Scene 1 v1.0 (tested 2026-12-17) (CONFIRMED)`.

### 4.2 MCP tools

What was used and works: `execute_sas_code` (including `fresh_session`), `query_data` (FedSQL against compute librefs), `list_castables` and `find_folder`.

What does **not** work for this build: `upload_file` with a local `file_path`. The server is remote and cannot read files on Jeff's PC, so the pinned GitHub URL is used instead.

**Payload note:** each call returns the full SAS log and listing to the client, in this case Claude. Only aggregated synthetic results are returned. With a real client the same data flow applies: do not claim that nothing leaves SAS.

## 5. GitHub Copilot (VS Code Agent Mode): NOT TESTED

Claude Code cannot operate VS Code. Working Claude Code MCP connectivity does **not** prove GitHub Copilot connectivity.

Prepared: `demo/prompts/scene1_github_copilot_prompts.md`, `.github/copilot-instructions.md`, and the approved call files. The steps Jeff must perform are in `KP_RX_DEMO_RUNBOOK.md` §2.

## 6. SAS Viya Copilot: NOT TESTED

No MCP tool reaches the Viya Copilot panel. Viya Copilot has not explained or edited anything.

What **is** tested is the **manually prepared reference enhancement** (`demo/scene2/calculate_variances_with_pct.sas`, written by Claude Code) and the regression harness that will test whatever Viya Copilot produces:

| Test | Result |
|---|---|
| Gates PASS for original, enhanced and rolled-back runs | PASS |
| All original category columns, total, category PVM, drug PVM, report PVM and contributor ranks unchanged (PROC COMPARE SYSINFO 0) | PASS (6 tests) |
| New percentage = 100 × category variance / total, checked by independent SQL | PASS (max gap 0) |
| Shares add to 100 for a nonzero total | PASS |
| Fixture +300 / −100 → 150% and −50% | PASS |
| Fixture +500 / −500 → shares missing, flagged NOT_APPLICABLE_ZERO_TOTAL, run PASS | PASS |
| Rollback restores original output exactly and removes the column | PASS (2 tests) |

**Loading from a server folder** (the way SAS Studio will load the Viya clone) was also tested. The pinned files were copied to a scratch folder `~/kp_rx_demo/src_test/sas`, and the Scene 2 test was run with `kprx_src` set to that path, including the patch: **14 / 14 PASS**. The scratch copy was deleted afterwards.

Actual enhanced output for Nov 2026: GLP1 **361.78%** of the net variance, ONCO −208.22%, IMMU −82.61%, CARD 55.73%, INSUL −35.23%, RESP 11.54%, BEHV −2.99%. These add to 100. GLP1 exceeds 100% because other categories offset it.

## 7. Scene 3: forecasting

### 7.1 Design as run

- Target: monthly actual spend, summed from the Scene 1 actual drug rows.
- Origins: 36, 40, 44 and **48 (primary)**. Horizon 12. Primary holdout: Dec 2025 to Nov 2026.
- Future predictor values at each origin: PROC ESM `MODEL=LINEAR` projections fitted only on months up to the origin. The same projections are used by every model that includes that predictor.
- A: PROC ESM `MODEL=WINTERS`.
- A2 to H: PROC HPFDIAGNOSE (ARIMAX family only, MAPE criterion) → PROC HPFENGINE. Inputs are `CONTROLLABLE`, taking their future values from the projections.
- Variants: **FORCED** (`REQUIRED=YES`) and **SELECT** (`REQUIRED=MAYBE`).

**This is a SAS code reference run, not the Visual Forecasting project.** VF may identify different models.

### 7.2 Actual results (MAPE %, lower is better)

| Config | Inputs | Primary origin MAPE | vs A2 | vs A | Average over 4 origins | Origins better than A2 |
|---|---|---:|---:|---:|---:|---:|
| A | ESM Winters, history only | 2.671 | +0.053 | 0 | **2.452** | 2 of 4 |
| A2 | ARIMAX, no inputs | 2.618 | 0 | −0.053 | 2.982 | — |
| B | members (forced) | 2.445 | −0.173 | −0.226 | 3.003 | 2 of 4 |
| C | LOB shares (forced) | 3.308 | +0.690 | +0.637 | 3.890 | 0 of 4 |
| D | age shares (forced) | 3.078 | +0.460 | +0.407 | 4.360 | 0 of 4 |
| E | female share (forced) | 2.527 | −0.091 | −0.144 | 2.777 | 3 of 4 |
| F | members + LOB (forced) | **2.225** ⚠ | −0.393 | −0.446 | 3.397 | 2 of 4 |
| G | age + gender (forced) | 2.974 | +0.356 | +0.303 | 3.922 | 0 of 4 |
| H | all 8 candidates (forced) | 2.942 | +0.324 | +0.270 | 5.448 ⚠ | 0 of 4 |
| B-H | same, SELECT variant | 2.618 (no input kept at origin 48) | 0 | −0.053 | 2.98 to 4.45 | 0 of 4 |

⚠ The F forced run at origin 48 and the H forced run at origin 40 issued "estimates may not have converged" warnings. F's best primary-origin MAPE therefore comes from a model whose estimates may not have converged, and should not be presented as a clean win.

**What the actual numbers show (synthetic data only):**
1. **No input set improved accuracy consistently.** The ESM benchmark had the lowest average error across the four origins.
2. On the single primary holdout, B, E and F beat A2. But **E (female share) has no effect at all in the generator.** Its apparent gain is chance or correlation, which shows why one holdout is weak evidence.
3. **Automatic selection (SELECT) kept no inputs at the primary origin.** At earlier origins it kept `members` (B, F, H at origin 36), `share_age_65p` (D, G, H at origin 40) and `share_female` (E, G, H at origin 36). Being selected did not mean being more accurate.
4. **Every model under-forecast the holdout** (bias −$0.2M to −$1.2M per month at origin 48, except F +$0.24M). The likely cause is the 2026 GLP-1 demand surge (`ACCEL`), a product-specific shock that none of the membership or demographic inputs carry.

### 7.3 Forecast tests

| Test | Result |
|---|---|
| Projections use only data up to each origin | PASS |
| After each origin: spend missing, inputs = stored projections | PASS |
| At or before each origin: inputs = canonical history | PASS |
| 64 model × origin runs present (16 per origin) | PASS |
| Every run has exactly the 12 months after its origin | PASS |
| Every ARIMAX run produced a forecast (OK or WARNING) | PASS (58 OK, 2 WARNING) |
| Identification used exactly the months up to each origin | PASS |
| No month excluded from MAPE (all actuals > 0) | PASS |
| MAPE, MAE and bias from two independent calculations agree | PASS (max gap 8.9e-16) |

`visual-forecasting/score_vf_export.sas` was tested with a stand-in export built from the code A2 forecasts. It reproduced MAPE 2.6180 and MAE $1,209,532.13, and it refused an export with only 11 of 12 holdout months.

### 7.4 Visual Forecasting: NOT CREATED

No MCP tool creates or runs a Visual Forecasting project, and this build did not use the VF UI. The input table is ready: `CASUSER.KPRX_S3_VF_INPUT_O48.sashdat` is saved in Jeff's personal caslib and is not loaded in memory or promoted. The setup steps are in `visual-forecasting/VF_SETUP_GUIDE.md`.

---

## 8. Errors found during the build and how they were fixed

| # | Problem | How found | Fix (commit) |
|---|---|---|---|
| 1 | Open-code `%if` without `%do` | SAS error | `55532dd` |
| 2 | Category sensitivities dropped, so utilization was missing | SAS notes, $0 spend | `f4a8b78` |
| 3 | Commas inside regex patterns broke `%sysfunc` | SAS error | `902059e` |
| 4 | Status variable became local before the routine declared it global | SAS error; the gate correctly blocked output | `8e0452c` |
| 5 | A missing value in a check compared as "≤ tolerance" (SAS treats missing as smallest) and so passed | code review before fixture tests | `43c75f3` |
| 6 | Missing spend was labelled NEGATIVE_VALUE and its difference counted as 0 | **fixture case 8 failed** | `b6a2577` |
| 7 | Tie-order test variable was 1 character long (a test bug, not an analysis bug) | fixture case 12 | `b6a2577` |
| 8 | `%let` inside included files became local to `%kprx_include` | SAS error | `a547234` |
| 9 | ARIMA convergence warnings do not change SYSCC, so they were not attributed | review of the log against the model log | `cad1f13` |
| 10 | CSV echo dropped and wrapped long lines | row-count check on the exported files | `907bfe2`, `156ccd0` |
| 11 | VF scorer referenced an alias as `calculated` | SAS error in its test | `2a7a4ae` |

## 9. Unresolved limitations

1. GitHub Copilot, Viya Copilot and the Visual Forecasting UI are untested (sections 5-7).
2. The finance assumptions (budget growth and price rates, entrant/exit conventions, observed-versus-assigned labels) were approved by Jeff on December 18, 2026. No pharmacy finance expert reviewed them; the basis was a check against public drug-trend sources (`demo/BUDGET_ASSUMPTION_CHECK.md`).
3. Scene 3 predictor projections use one pre-specified method (Holt linear). A different method could change the B-H results. It was not tuned, and should not be tuned after seeing results.
4. The ARIMAX reference uses HPF procedure defaults. Visual Forecasting may identify different models and may report retained inputs differently. VF results must be scored with `score_vf_export.sas`, not taken from VF's internal holdout, because that would use realized future predictors.
5. Two ARIMAX runs had convergence warnings (F forced origin 48, H forced origin 40). They are disclosed in the results.
6. The live call files read the programs from the Viya clone. **Tested 2026-12-18**: the three Scene 1 call files, run as saved in `@repos/kp-fin-rx-forecasting` (branch `claude/kp-rx-build`, commit `ca4a652`), each reported "Approved code version: KPRX Scene 1 v1.0 (tested 2026-12-17) (CONFIRMED)". All 5 digests matched, including the recomputed `run_spending_investigation.sas` digest. The gate was PASS and SYSCC was 0. Step 3 passed 17/17 checks. Totals were identical to the December 17 run: total delta +$944,333.80, and GLP1 V/M/P +2,976,946.14 / -41,088.16 / +480,581.30. If any approved program changes, recompute and update `demo/approved/approved_versions.txt`, or the investigation will (correctly) refuse to run.
7. Demo tables live in Jeff's SAS home folder (`~/kp_rx_demo/data`), not in Git. Rebuild by submitting `sas/run_full_build_job.sas` (about 1 minute); `run_full_build.sas` alone fails because the setup file has not run.
8. The version check is a guard against forgetting to pull and against accidental edits. It is not tamper-proof: someone could edit a program and the approved list together, but that edit would be visible in Git.

## 10. Generator 1.1.1: extra GLP-1 NDC packages (December 18, 2026)

**What changed:** `generate_pharmacy_data.sas` splits the Agent A pen and Agent B pen rows into a single-pen NDC and a 3-pen carton NDC (same GPI-14, same price per fill), so the GLP-1 drill-down shows NDCs inside a GPI-14. No approved Scene 1 program changed, so `approved_versions.txt` is unchanged.

- **1.1.0** (commit `1197b74`) summed the Scene 3 target from the split rows.
- **1.1.1** (commit `d32ec6f`) sums it from the rows before the split, in 1.0.0 row order. See "Finding" below for why.

### 10.1 Package split checks (1.1.0 code, run in WORK against the stored 1.0.0 tables, KPRX read-only)

The split logic is the same in 1.1.0 and 1.1.1. The generator was sent as code text (section header comments trimmed, logic identical). Log: no ERROR or WARNING lines. One "missing values were generated" note comes from unchanged 1.0.0 code (`ifn` evaluates both branches).

| Test | Expected | Observed | Result |
|---|---|---|---|
| Rows of all other products identical to 1.0.0 (PROC COMPARE, exact) | 0 | 0 | PASS |
| Row count of other products, 1.0.0 vs 1.1.0 | 1,979 | 1,979 | PASS |
| Split parent rows matched (2 products × 72 months) | 144 | 144 | PASS |
| Every parent row split into exactly 2 packages | 0 failures | 0 | PASS |
| Package quantities add to the 1.0.0 parent quantity | 0 failures | 0 | PASS |
| Package spend adds to the 1.0.0 parent spend (within $0.005) | 0 failures | 0 | PASS |
| Scene 3 history spend and members equal 1.0.0 (within $0.005) | 0 failures, 60 months | 0, 60 | PASS |
| Unique scenario × month × NDC | 0 | 0 | PASS |
| No missing or negative quantity or spend | 0 | 0 | PASS |
| Spend = quantity × unit price (within $0.005) | 0 | 0 | PASS |
| Zero-quantity rows have spend 0 and no price | 0 | 0 | PASS |
| Every NDC is in RX_DRUG_MASTER | 0 | 0 | PASS |
| Budgeted NDCs = NDCs dispensed Dec 2025 | 0 | 0 | PASS |
| RX_DRUG_MASTER rows | 33 | 33 | PASS |
| RX_DRUG_MONTH rows | 2,267 | 2,267 | PASS |
| GLP-1 GPI-14s with 2 NDCs | 2 | 2 | PASS |

### 10.2 Finding: Scene 3 input selection is fragile

A full build on 1.1.0 (from the Viya clone) passed every stage, but Scene 3 changed. With the split rows, each monthly target equals 1.0.0 to the cent but differs at the floating-point level (largest gap $1.5e-8), because more rows are added. That alone flipped HPFDIAGNOSE's automatic selection at origin 48: SELECT variants C, F and H kept `share_lob_exchange` (MAPE 1.925%) instead of no input (2.618%). The ESM benchmark still had the lowest 4-origin average.

**Fix (1.1.1):** sum the target from the pre-split rows. Tested in WORK with both generators fetched from pinned commits: PROC COMPARE of the 60-month history, 1.0.0 vs 1.1.1, criterion 0: all values exactly equal; the target's bits differ in 0 of 60 months.

**What it means for the demo:** the selection result at origin 48 sits on a knife edge. Any change to the history, however small, can change which inputs SELECT keeps, and VF may select differently from this code run. This supports the Scene 3 message that a selected input is weak evidence; do not present a selection result as stable.

### 10.3 Full build on 1.1.1 (pinned commit `d32ec6f`, run from the GitHub raw URL)

| Stage | Result |
|---|---|
| `validate_demo_data` (incl. rerun determinism) | 17 / 17 PASS |
| `validate_analysis` | 152 / 152 PASS |
| `validate_version_check` | PASS (CONFIRMED) |
| Scene 1 investigation gate | PASS, 17 / 17 |
| `validate_scene2_enhancement` | 14 / 14 PASS |
| `validate_forecast_results` | 9 / 9 PASS |
| Overall | **PASS**, SYSCC = 0 |

The log has the 5 expected ERROR lines from deliberate failure tests and the same 2 ARIMAX convergence warnings (F forced origin 48, H forced origin 40).

**Compared with the 1.0.0 exports in Git:** `s3_comparison.csv`, `s3_metrics.csv`, `s3_model_log.csv`, `s3_predictor_profile.csv` and `validation_forecast.csv` are byte-identical. `validation_data.csv` differs only in the RX_DRUG_MONTH digest. Scene 1 files differ only by the new NDC rows, values in the last floating-point digits, and the two one-cent display changes below.

**Scene 1 on 1.1.1 data:** CONFIRMED, gate PASS, 17/17 checks. Total, category variance, category volume and price, report total and the 3 PVM exceptions are unchanged. Two figures move by one cent from rounding when the price per fill is split across packages: GLP1 mix −$41,088.15 (was −$41,088.16) and Agent A GPI-14 price +$47,615.11 (was +$47,615.12).

| NDC | Drug | $ change | Volume | Mix | Price |
|---|---|---:|---:|---:|---:|
| 00000110102 | Agent A pen 3-pen carton | +3,051,466.80 | +409,439.82 | +2,614,649.32 | +27,377.66 |
| 00000110101 | Agent A pen | −725,788.71 | +955,513.19 | −1,701,539.36 | +20,237.45 |
| 00000120101 | Agent B pen | +507,338.60 | +750,799.39 | −517,183.10 | +273,722.31 |
| 00000150101 | Agent E pen (budget price assigned) | +420,051.11 | 0.00 | +420,051.11 | 0.00 |
| 00000120102 | Agent B pen 3-pen carton | +274,103.10 | +404,159.13 | −277,471.69 | +147,415.66 |
| 00000140101 | Agent D daily | −118,362.00 | +144,345.84 | −258,213.71 | −4,494.13 |
| 00000130101 | Agent C oral | +7,630.39 | +312,688.76 | −321,380.72 | +16,322.35 |
| | **GLP-1 total** | **+3,416,439.29** | **+2,976,946.14** | **−41,088.15** | **+480,581.30** |

**Not re-tested:** the Scene 1 live call files from the Viya clone (Jeff needs to pull `d32ec6f` in SAS Studio first) and the Visual Forecasting project (not yet created). `CASUSER.KPRX_S3_VF_INPUT_O48` was rebuilt; its values are unchanged because the history is identical.
