# Scene 1 Prompts: GitHub Copilot (VS Code Agent Mode) + SAS MCP Server

**Status:** The SAS calls behind these prompts were tested through the SAS MCP Server with **Claude Code** as the client (see `KP_RX_TEST_RESULTS.md` §4). **They have not been tested with GitHub Copilot.** Rehearse them in VS Code before January 6 (`KP_RX_DEMO_RUNBOOK.md` §2).

**Focus (decided 2026-12-18):** Scene 1 shows that an agent can run approved SAS programs safely and make the analyst's job easier. KP named price, volume and mix as a use case for agents, so it stays in the demo. The **method and its rules are not walked through live**: Copilot reports the three effects in plain language, says the checks passed, and adds one sentence that the split is not a cause. Method detail is in the Q&A backup at the end of this file.

**How the calls work:** The prompts use plain business language. `.github/copilot-instructions.md` maps each phrase to a file ("approved budget variance program" → `rx_budget_variance.sas`, and so on), so the presenter never types a tool or file name. GitHub Copilot calls the MCP tool `execute_sas_code` and sends the text of one file from `demo/approved/`, about 10 lines. That file tells SAS to load the approved investigation program **saved in the Viya project folder** and run it. Before running, SAS confirms the program matches the approved, tested version; the output title says `(CONFIRMED)`. Copilot does not write the price-volume-mix code.

**Approval:** Before each call, the presenter reads the SAS text Copilot is about to send and clicks VS Code's tool-confirmation button. Expected behaviour, still to be verified: VS Code shows the tool name and its input and waits for **Continue**. Do not turn on auto-approve for this demo.

---

## Prompt 1: start (about 3 minutes)

```
Using our outpatient pharmacy data, compare actual spending with our drug-level budget for November 2026.
Use our approved SAS budget variance program. Show me the code before you run it and wait for my approval.
Then show the total dollar and percent variance, the categories ranked by contribution, and whether the SAS checks passed.
```

**What to check before approving:** the code Copilot shows should be `demo/approved/rx_budget_variance.sas`, about 10 lines, starting `/* Pharmacy budget variance: total and by drug category`. If it is longer, or Copilot wrote its own SAS, reject it and re-prompt: "Use the approved program in demo/approved/rx_budget_variance.sas, unchanged." Talk track: "It's running our approved program, and SAS confirms the version before it calculates anything."

**Expected SAS evidence (tested values):** `Approved code version: KPRX Scene 1 v1.1 (tested 2026-12-18) (CONFIRMED)`; budget $45,477,556.64; actual $46,421,890.44; **+$944,333.80 (+2.08%)**; gate PASS; GLP1 ranked first at +$3,416,439.29.

**Talk track check:** Copilot should call this a difference from the budget. It should not call it an overrun "caused by" anything yet.

## Prompt 2: price, volume, mix and products (about 5 minutes)

```
For the category with the largest difference, run our approved price-volume-mix and drug contributors program. Show me the code before you run it.
Then tell me in plain language how much came from volume, mix and price, the top three drugs by GPI-14 and the NDC products behind them, and whether the SAS checks passed.
```

**What to check before approving:** the code should be `demo/approved/rx_drug_contributors.sas`, about 20 lines, starting `/* Pharmacy budget variance: top GPI-14 and NDC drug contributors in GLP-1`. This one call runs all three steps (variance, price-volume-mix, products). Its last block prints the GPI-14 roll-up that the approved program builds, only when every check passes. Re-prompt if needed: "Use the approved program in demo/approved/rx_drug_contributors.sas, unchanged."

**Expected (data 1.1.1 and 1.1.2):** gate PASS, **17 checks PASS**. GLP-1 difference +$3,416,439.29: volume **+$2,976,946.14**, mix **−$41,088.15**, price **+$480,581.30**.

Top three drugs (GPI-14), from the last table in the output:
- Agent A pen **+$2,325,678.09** (2 NDCs: 3-pen carton +$3,051,466.80, single pen −$725,788.71)
- Agent B pen **+$781,441.70** (2 NDCs: single pen +$507,338.60, 3-pen carton +$274,103.10; price +$421,137.97)
- Agent E pen **+$420,051.11** (1 NDC; new product with no budget line, price **assigned**, all of it mix)

A good answer is short: three effects, three drugs with their products, checks passed, and one sentence that this splits the difference but does not say why it happened. Copilot should take the GPI-14 totals from the SAS table, not add up NDC rows itself.

**Talk track:** "That's the price, volume and mix breakdown you described as a use case for agents. I asked in one sentence; SAS ran the approved calculation and checked its own work."

**If Copilot launches into the method or the exception rules:** let it finish or say "keep it short", then move on. Do not explain the formulas live; use the Q&A backup if someone asks.

## Prompt 3 (optional): Copilot writes new code: is this one month, or a trend? (about 3 minutes)

This shows that Copilot can write new SAS code, not only run approved programs. The question is the natural next one after Prompt 2: when did the GLP-1 gap start, and how big is it for the year?

```
Write SAS code that charts GLP-1 budget versus actual spending by month for 2026, and adds up the year-to-date difference.
Show me the code and wait for my approval before running it. Then tell me when the gap started to grow, and confirm that November matches what the approved program reported. Save the results page into my live_results folder and open it.
```

One prompt covers the code, the answer and the chart. "My live_results folder" means `demo/live_results/`.

**What to check before approving:** short, readable code: a monthly sum, a running total, one chart, one table and a November comparison. The tested reference version is `demo/approved/rx_glp1_monthly_trend_reference.sas`. Copilot's code will differ in detail; the numbers must not.

**Expected (tested Dec 18, 2026):** GLP-1 is over budget every month. January to June: +$0.8M to +$1.6M a month. **July: +$2.8M (20.3%)**, and it stays high (peak +$3.9M in September). **Year to date: +$23,600,424.** November: **+$3,416,439.29 = MATCH** with the approved program.

**Talk track:** "I asked a new question in plain English. Copilot wrote the SAS, I reviewed it, and it checked itself against the approved number we just saw." Copilot reports *when* the gap grew, not *why*. If asked, the presenter says July is when the new GLP-1 product launched and a price increase took effect.

### Show the chart

The chart in the SAS results link appears as a **black box** in a browser: the Viya file server blocks the styling the chart needs (diagnosed Dec 18, 2026). A downloaded copy displays correctly, which is why the prompt ends with "Save the results page into my live_results folder and open it."

**Expected:** after the run, Copilot calls the SAS MCP tool `download_file` with the `html_results_file_id` from the run, saves the page as `demo/live_results/glp1_monthly_trend.html`, and opens it (VS Code Simple Browser, or the default browser via the terminal; approve the command). The chart and table display normally. `demo/live_results/` is Git-ignored, so these files are never committed.

**If Copilot skips the save step:** say "Save the results page from that run into my live_results folder and open it." **If it cannot save or open it:** open `demo/live_results/` in the VS Code Explorer and double-click the file, or skip the chart and use the table and Copilot's summary.

**Status:** this exact prompt, including the save-and-open step, was run end to end with Claude Code on Dec 18, 2026 (November MATCH; chart displayed from `demo/live_results/glp1_monthly_trend.html`). **Not yet tested with GitHub Copilot.**

The previous optional prompt (a category summary checked against `KPRX.VAR_CATEGORY`) is kept as a backup in `demo/approved/rx_category_summary_reference.sas`.

## Prompt 4: close (about 1 minute)

```
In three bullets: what I asked, what SAS ran and checked, and what I would have had to do by hand without this.
```

**Must include:** the figures come from SAS, not the AI, and SAS confirmed the approved version and passed its checks. The third bullet is the "makes life easier" moment: the presenter adds what the analyst's manual process looks like today, from the discovery notes. (The presenter, not Copilot, says the data is synthetic.)

---

## Q&A backup (not shown live)

Use these only if someone asks. Saved results from the tested run are in `demo/results/`.

- **How is the split done?** In a fixed order: volume (change in total units at budget mix and prices), then mix (change in each drug's share, at budget prices), then price (change in cost per unit). The three parts add up exactly to each drug's difference, so nothing is left over. A different order would give different amounts; it is arithmetic, not a cause. Code: `sas/analyze_spending_drivers.sas`, header comment.
- **What about new or dropped drugs?** A drug with no budget line (GLP-1 Agent E pen, +$420,051.11) has no budget price, so SAS assigns its actual price to the budget side by a set rule; all of its difference shows as mix. Dropped drugs (Oncology Agents C and D, −$1,917,933.26 together) get the reverse rule. SAS flags these as **assigned, not observed** prices and lists them in `demo/results/pvm_exceptions.csv`.
- **What do the checks prove?** That the parts add up to the totals, the totals match actual minus budget, and no observed price was replaced by an assigned one. They do not prove the budget is right or say why spending changed.
- **Can I see just the category split?** Say "run our approved price-volume-mix program" (`demo/approved/rx_price_volume_mix.sas`). It prints all seven categories, the report total (volume +$1,092,791.97, mix −$543,014.60, price +$394,556.43), the exceptions summary and 14 checks.

---

## If something goes wrong

| Symptom | Action |
|---|---|
| Copilot does not see the SAS MCP tools | Switch to the Claude Code fallback (runbook §2, Fallback A) or show the saved output in `demo/results/`, labelled as prepared. |
| Copilot does not find the approved program, or writes its own SAS | Reject the call. Re-prompt with the file name: "Use the approved program in demo/approved/rx_budget_variance.sas, unchanged." (Prompt 2: `rx_drug_contributors.sas`.) |
| Copilot rewrites or summarises the SAS before sending it | Reject the call. Re-prompt: "send the file contents exactly, unchanged". |
| Gate shows FAIL | Narrate the failed checks. **Do not explain the numbers.** (This is the designed behaviour.) |
| Call is slow (more than 60 seconds) | Show the saved results in `demo/results/`, labelled as prepared (runbook §2, Fallback B). |
