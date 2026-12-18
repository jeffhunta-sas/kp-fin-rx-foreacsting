# KP Pharmacy Finance Demo: Runbook

**Demo:** January 6, 2027. Scene 1 is 15 minutes, Scene 2 is 10 and Scene 3 is 8. Prepared content must end by minute 60.
**Master plan:** `KP_RX_IMPLEMENTATION_PLAN.md`. Test evidence: `KP_RX_TEST_RESULTS.md`.

Status key: ✅ tested by Claude Code on Dec 17 · 🔲 to be done or rehearsed by Jeff · ⚠ known limitation

---

## 1. One-time setup (Jeff)

| # | Step | Status |
|---|---|---|
| 1.1 | Review and approve the finance assumptions (`KP_RX_DATA_DICTIONARY.md` §4), the PVM conventions and the exception wording. | ✅ Dec 18 (basis: `demo/BUDGET_ASSUMPTION_CHECK.md`) |
| 1.2 | Review the pull request for branch `claude/kp-rx-build` and merge it. | 🔲 |
| 1.3 | In SAS Studio: pull the Viya clone `@repos/kp-fin-rx-forecasting` so `sas/`, `demo/` and `visual-forecasting/` appear there. Run `demo/approved/rx_budget_variance.sas` once and check the title ends `(CONFIRMED)`. | ✅ Dec 18 (branch `claude/kp-rx-build`, under the old name `scene1_step1_variance.sas`); repeat after merging to master, now with the renamed file |
| 1.4 | Data already exists in `~/kp_rx_demo/data`. To rebuild everything (about 1 minute), submit `sas/run_full_build_job.sas` from the Viya clone (in SAS Studio or as a background job) and confirm the last log line reads `KPRX FULLBUILD: overall=PASS SYSCC=0`. Do not submit `run_full_build.sas` by itself: it needs `kp_rx_setup.sas` to run first, and fails with "macro KPRX_INCLUDE not resolved" and "Libref KPRX is not assigned" without it. A passing log still shows 5 ERROR lines from deliberate failure tests and 4 WARNING lines from 2 ARIMAX runs that may not have converged. | ✅ (last run Dec 18, PASS, data 1.1.1) |
| 1.5 | Configure the SAS MCP Server in VS Code for GitHub Copilot Agent Mode, using the same server your Claude Code connection uses. Keep the URL and any token in your VS Code user settings, **not in this repo**. | 🔲 |
| 1.6 | Check VS Code's tool-approval behaviour: Copilot must show the `execute_sas_code` input and wait. Leave auto-approve off. | 🔲 |
| 1.6a | Rehearse optional prompt 3 with Copilot, including "save the results page … and open it". Check that Copilot can call `download_file`, saves into `demo/live_results/`, and that the chart displays. | 🔲 (tested with Claude Code Dec 18) |
| 1.7 | Verify Viya Copilot in SAS Studio: explain code, suggest an edit, insert an edit. Record what works. | 🔲 |
| 1.8 | Build and run the Visual Forecasting project (`visual-forecasting/VF_SETUP_GUIDE.md`), score it, and take screenshots. | 🔲 |

## 2. Scene 1: GitHub Copilot + SAS MCP (15 minutes)

**Before the session:** open VS Code on the repo, start a new Copilot Agent chat, and confirm the SAS MCP tools are listed. Run step 1 once as a warm-up, so the SAS compute session is started. Check that its output says `(CONFIRMED)`.

**How to explain it to the audience:** "The approved investigation program is saved in our Viya project. Copilot asks SAS to run it. Before running, SAS checks that the program is exactly the version we tested; if anyone had changed it, it would refuse."

**Focus:** the message is that SAS works with agents and makes the analyst's job easier. Price, volume and mix stay in (KP named it as a use case for agents), but **do not walk through the method or the exception rules live**. One sentence is enough: "This shows where the difference sits, not why it happened." Method questions go to the Q&A backup at the end of the prompts file.

| Min | Action | Expected evidence | Fallback point |
|---|---|---|---|
| 0-2 | Say the data is synthetic and the comparator is a **synthetic drug-level budget**. | — | — |
| 2-5 | Prompt 1 (`demo/prompts/scene1_github_copilot_prompts.md`). **Read the SAS code**, approve it. | Approved version CONFIRMED; +$944,333.80 (+2.08%); GLP1 rank 1; gate PASS | A: no MCP tools |
| 5-10 | Prompt 2: price, volume, mix and top products in one call. Approve. | GLP1 volume +$2.98M, mix −$0.04M, price +$0.48M; top GPI-14 drugs Agent A pen +$2.33M (3-pen carton +$3.05M, single pen −$0.73M), Agent B pen +$0.78M, Agent E pen +$0.42M (new, assigned price); 17 checks PASS | B: call fails or slow |
| 10-13 | Optional prompt 3 (one prompt): Copilot writes a GLP-1 monthly trend, you approve the code, and it saves the results page into `demo/live_results/` and opens it to show the chart. | gap jumps in July; year to date +$23,600,424; November MATCH; chart displays from `demo/live_results/` | skip the chart and use the table; skip the prompt if short of time |
| 13-15 | Prompt 4: close. Add what the analyst's manual process looks like today. | three bullets; figures credited to SAS | — |

**Fallback A: Copilot cannot use SAS MCP.** Say "switching to our backup client". In Claude Code, ask it to send the same `demo/approved/` files with `execute_sas_code`. This path was tested end to end on Dec 17.
**Fallback B: SAS is unavailable or slow.** Open `demo/results/` (`var_category.csv`, `pvm_category.csv`, `pvm_exceptions.csv`, `contrib_ndc.csv`, `inv_checks.csv`) and say: **"These are saved outputs from the tested run on December 17, not a live run."**

## 3. Scene 2: SAS Viya Copilot (10 minutes)

| Min | Action | Expected | Fallback |
|---|---|---|---|
| 0-1 | Open `sas/run_spending_investigation.sas` from the Viya clone. Say this is the same saved program Scene 1 just ran, and point to the Scene 1 output title. | title ends `Approved code version: KPRX Scene 1 v1.1 (tested 2026-12-18) (CONFIRMED)` | — |
| 1-4 | Viya Copilot Prompt 1, explain (`demo/prompts/scene2_viya_copilot_prompts.md`). Correct any wrong statement. | mentions fixed order, conventions, gate | C |
| 4-7 | Open `calculate_variances.sas`. Prompt 2, enhancement. **Review** the change. Save it as `calculate_variances_copilot.sas`. | additions only; divides by total variance; zero-total branch | D |
| 7-9 | Run `validate_scene2_enhancement.sas` with `kprx_s2_patch` set to the new file. | 14 / 14 PASS; GLP1 361.78% | D |
| 9-10 | Show that the original file is unchanged (Git status) and the rollback test passed. | — | — |

**Fallback C: explanation fails.** Walk through the header comment and the method block of `analyze_spending_drivers.sas` yourself.
**Fallback D: Copilot cannot edit.** Open `demo/scene2/calculate_variances_with_pct.sas` and say: **"This change was prepared manually and tested; Viya Copilot did not write it."** Run the same test. It passed 14 / 14 from a server folder on Dec 17.

## 4. Scene 3: Visual Forecasting (8 minutes, pre-executed only)

Follow `visual-forecasting/VF_SETUP_GUIDE.md` §6. Do not run pipelines live.

**What the code reference run found (synthetic):**
- ESM had the lowest average error across 4 origins (2.45% MAPE).
- No input set improved accuracy consistently.
- On the single Nov 2025 origin, F (members + LOB) looked best at 2.23%, but its estimates may not have converged.
- Female share "helped" there too, although the generator gives gender no effect at all. Use this to show why one holdout and a selected input are weak evidence.

**Fallback E: the VF project is not ready.** Show `demo/results/s3_comparison.csv` and say: **"This is a SAS code reference run of the same design, not the Visual Forecasting project."**

## 5. Decision points on the day

| If… | Then… |
|---|---|
| The gate says FAIL in Scene 1 | Narrate the failed checks; that is the safeguard working. Do not explain the numbers. |
| Copilot paraphrases the SAS code before sending | Reject the call and re-prompt "send the file contents exactly". |
| Scene 1 runs past 15 minutes | Skip optional prompt 3. |
| Copilot starts explaining the price-volume-mix method or exception rules | Say "keep it short" and move on. Use the Q&A backup in the prompts file only if someone asks. |
| Scene 2 runs long | Skip the rollback talk; the test output already shows it. |
| Any number on screen differs from the expected values here | Stop and check `inv_checks` / the gate. The data may have been rebuilt from a different commit. |
| Output says "investigation NOT run" / version not confirmed | The Viya copy differs from the approved version: usually a missed pull or an unsaved edit. Pull in SAS Studio and rerun. If that's not possible live, narrate it as the safeguard working, then use Fallback B. |

## 6. What not to claim

- That Copilot, GitHub or Viya, authored the price-volume-mix method. It was written and tested in advance.
- That nothing leaves SAS. Results and logs are returned to the AI client.
- That any predictor causes spending or would help KP's real forecasts.
- That Viya Copilot or VF steps worked, unless you saw them work in rehearsal.
- That assigned prices are observed prices.
