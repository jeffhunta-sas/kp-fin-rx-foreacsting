# Scene 1 Prompts: GitHub Copilot (VS Code Agent Mode) + SAS MCP Server

**Status:** The SAS calls behind these prompts were tested through the SAS MCP Server with **Claude Code** as the client (see `KP_RX_TEST_RESULTS.md` §4). **They have not been tested with GitHub Copilot.** Rehearse them in VS Code before January 6 (`KP_RX_DEMO_RUNBOOK.md` §2).

**How the calls work:** The prompts use plain business language. `.github/copilot-instructions.md` maps each phrase to a file ("approved budget variance program" → `rx_budget_variance.sas`, and so on), so the presenter never types a tool or file name. GitHub Copilot calls the MCP tool `execute_sas_code` and sends the text of one file from `demo/approved/`, about 10 lines. That file tells SAS to load the approved investigation program **saved in the Viya project folder** and run one step. Before running, SAS confirms the program matches the approved, tested version; the output title says `(CONFIRMED)`. Copilot does not write the price-volume-mix code.

**Approval:** Before each call, the presenter reads the SAS text Copilot is about to send and clicks VS Code's tool-confirmation button. Expected behaviour, still to be verified: VS Code shows the tool name and its input and waits for **Continue**. Do not turn on auto-approve for this demo.

---

## Prompt 1: start (about 3 minutes)

```
Using our outpatient pharmacy data, compare actual spending with our drug-level budget for November 2026.
Use our approved SAS budget variance program. Show me the code before you run it and wait for my approval.
Then show the total dollar and percent variance, the categories ranked by contribution, and the validation gate.
```

**What to check before approving:** the code Copilot shows should be `demo/approved/rx_budget_variance.sas`, about 10 lines, starting `/* Pharmacy budget variance: total and by drug category`. If it is longer, or Copilot wrote its own SAS, reject it and re-prompt: "Use the approved program in demo/approved/rx_budget_variance.sas, unchanged." Talk track: "It's running our approved program, and SAS confirms the version before it calculates anything."

**Expected SAS evidence (tested values):** `Approved code version: KPRX Scene 1 v1.1 (tested 2026-12-18) (CONFIRMED)`; budget $45,477,556.64; actual $46,421,890.44; **+$944,333.80 (+2.08%)**; gate PASS; GLP1 ranked first at +$3,416,439.29.

**Talk track check:** Copilot should call this a difference from the budget. It should not call it an overrun "caused by" anything yet.

## Prompt 2: price, volume, mix (about 4 minutes)

```
For the leading contributing category, run our approved price-volume-mix program. Show me the code before you run it.
Explain the method (fixed order: volume, then mix, then price), show the three effects for that category and the report total,
show the SAS reconciliation checks, and list the PVM exceptions. Do not assign any unexplained amount to mix.
```

**Expected:** GLP1 volume +$2,976,946.14, mix −$41,088.15, price +$480,581.30, summing to +$3,416,439.29 (data 1.1.1 and 1.1.2; with 1.0.0 data, mix shows −$41,088.16 because of cent rounding). Report total: volume +$1,092,791.97, mix −$543,014.60, price +$394,556.43. Three exceptions with **assigned (not observed)** prices: the GLP-1 Agent E entrant, the Oncology Agent C exit and the Oncology Agent D zero quantity. All checks PASS.

## Prompt 3: drug drill-down (about 4 minutes)

```
Which GPI-14 and NDC products contributed most to the GLP-1 difference and to each effect?
Use our approved drug contributors program. Show me the code before you run it.
Show the numbers, say which prices were assigned by convention rather than observed, and show how the drugs reconcile to the category.
```

**Expected (data 1.1.1 and 1.1.2):** 7 NDCs in 5 GPI-14s. Top NDC is the Agent A pen 3-pen carton, +$3,051,466.80 (volume +$409,439.82, mix +$2,614,649.32, price +$27,377.66), while the Agent A single pen is −$725,788.71 (mix −$1,701,539.36): members moved from single pens to cartons. Agent A GPI-14 rolls up to +$2,325,678.09 (volume +$1,364,953.02, mix +$913,109.96, price +$47,615.11). Agent B GPI-14 +$781,441.70 (single pen +$507,338.60, carton +$274,103.10; both priced +$86.87 per fill). Agent E pen +$420,051.11 (new product: budget price **assigned** at $1,150.8250, all of it mix). GPI-14 roll-up checks PASS.

## Prompt 4 (optional): reviewed exploratory query (about 2 minutes)

```
Draft a simple SAS PROC SQL summary of November 2026 budget and actual spend by category from KPRX.RX_DRUG_MONTH, without changing the validated decomposition.
Show me all the code and wait for my approval before running it. After it runs, compare its category differences with KPRX.VAR_CATEGORY.
```

Review the drafted code against `demo/approved/rx_category_summary_reference.sas` (the tested reference version) before approving. **Expected:** every category difference matches the validated routine exactly.

## Prompt 5: close (about 1 minute)

```
Summarise what SAS calculated, what the checks prove, and what they do not prove. Keep it to five bullets.
```

**Must include:** the figures come from SAS, not the AI. The effects are an order-dependent arithmetic split, not causes. Assigned prices are conventions. (The presenter, not Copilot, says the data is synthetic.)

---

## If something goes wrong

| Symptom | Action |
|---|---|
| Copilot does not see the SAS MCP tools | Switch to the Claude Code fallback (runbook §4) or show the saved output in `demo/results/`, labelled as prepared. |
| Copilot does not find the approved program, or writes its own SAS | Reject the call. Re-prompt with the file name: "Use the approved program in demo/approved/rx_budget_variance.sas, unchanged." (Step 2: `rx_price_volume_mix.sas`; step 3: `rx_drug_contributors.sas`.) |
| Copilot rewrites or summarises the SAS before sending it | Reject the call. Re-prompt: "send the file contents exactly, unchanged". |
| Gate shows FAIL | Narrate the failed checks. **Do not explain the numbers.** (This is the designed behaviour.) |
| Call is slow (more than 60 seconds) | Run `rx_drug_contributors.sas` once. It prints all three steps. |
