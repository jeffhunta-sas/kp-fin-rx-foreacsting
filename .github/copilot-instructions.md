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

## Optional exploratory query

You may draft a **simple** PROC SQL summary if the user asks. Show it, wait for approval, and afterwards compare it with the validated table `KPRX.VAR_CATEGORY`. The reference version is `demo/approved/rx_category_summary_reference.sas`.
