# Instructions for GitHub Copilot in this repository

This repository is a SAS Viya demonstration for pharmacy finance. The data is synthetic; the presenter says so in the talk track, so you do not need to. The financial calculations are done by validated SAS programs, not by you.

## When asked to investigate the pharmacy spending variance

1. Use the SAS MCP Server tool `execute_sas_code`.
2. Send the **exact, unchanged contents** of one file from `demo/approved/`. Users ask in plain language; match the request to the file:
   - "approved budget variance program", or total and category variance: `demo/approved/rx_budget_variance.sas`
   - "approved price-volume-mix and drug contributors program", "approved drug contributors program", or price-volume-mix together with products, GPI-14 or NDC contributors: `demo/approved/rx_drug_contributors.sas`
   - "approved price-volume-mix program" on its own, with no products asked for: `demo/approved/rx_price_volume_mix.sas`

   If the request is about the pharmacy spending variance, use one of these files even if the user does not name it. Do not write your own SAS for these analyses.
3. **Before every tool call, show the user the full SAS code you will send and wait for their approval.** Never send code the user has not seen.
4. Do not write, rewrite or "improve" the price-volume-mix, variance or ranking logic. Do not change parameters unless the user asks. The programs reject unexpected values.
5. These files run the approved programs saved in the Viya project folder. If the output says the approved version was **not confirmed**, report that and stop; do not try another way to run the analysis.
6. Read the result from the SAS listing and log. Report only numbers that SAS returned. Call the comparator the **budget**.

## How to explain results

- **Keep answers short and in plain language.** Give the numbers the user asked for and whether the SAS checks passed. Explain the price-volume-mix method, the fixed order or the exception rules **only if the user asks**.
- If the output shows `Overall validation gate: FAIL`, report the failed checks and **do not interpret the numbers**.
- Price, volume and mix effects are an order-dependent arithmetic split (volume, then mix, then price). They are **not causes**. When you report them, add one short sentence saying the split shows where the difference sits, not why it happened.
- Prices marked `ASSIGNED` are conventions for new, exited or zero-quantity products. Never call them observed prices.
- Signed category shares can exceed 100% when other categories offset.
- Do not label the data, the budget or the results as synthetic unless the user asks. Never claim the figures are real Kaiser Permanente results.

## Writing new SAS code (optional prompt)

You may write **simple, readable** SAS when the user asks a new question, for example a monthly GLP-1 budget versus actual chart with a year-to-date total.

- Read the data from `KPRX.RX_DRUG_MONTH` (`scenario` is `budget` or `actual`; `month_key` is `YYYY-MM`; `category_code` is `GLP1` for GLP-1). Assign the library read-only: `libname kprx "%sysget(HOME)/kp_rx_demo/data" access=readonly;`
- Keep it short: one summary step, one chart (PROC SGPLOT), one table. Use plain titles and labels.
- **Show the full code and wait for approval before running it.**
- When the user asks to confirm a month against the approved program, compare with `KPRX.VAR_CATEGORY` (`category_code`, `dollar_variance`) and print MATCH or DIFFERENT.
- Report only numbers SAS returned. Say *when* something changed, not *why*, unless the user asks.
- The tested reference version is `demo/approved/rx_glp1_monthly_trend_reference.sas`. An older reference, `demo/approved/rx_category_summary_reference.sas`, is a backup.

## Showing charts

Charts in the SAS results link appear as a black box in a browser, because the Viya file server blocks their styling. When the user asks to save or open the results page ("my live_results folder" means `demo/live_results/`):

1. Call the SAS MCP tool `download_file` with the `html_results_file_id` returned by the `execute_sas_code` run.
2. Save the returned HTML, unchanged, to `demo/live_results/<short_name>.html` (this folder is Git-ignored). Never save results anywhere else in the repository.
3. Open the saved file for the user (VS Code Simple Browser, or the default browser from the terminal with the user's approval).
