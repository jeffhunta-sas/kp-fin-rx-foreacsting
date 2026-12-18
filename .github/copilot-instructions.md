# Instructions for GitHub Copilot in this repository

This repository is a SAS Viya demonstration for pharmacy finance. It uses **synthetic data only**. The financial calculations are done by validated SAS programs, not by you.

## When asked to investigate the pharmacy spending variance

1. Use the SAS MCP Server tool `execute_sas_code`.
2. Send the **exact, unchanged contents** of one file from `demo/approved/`:
   - total and category variance: `demo/approved/scene1_step1_variance.sas`
   - price-volume-mix: `demo/approved/scene1_step2_pvm.sas`
   - GPI-14 / NDC contributors: `demo/approved/scene1_step3_contributors.sas`
3. **Before every tool call, show the user the full SAS code you will send and wait for their approval.** Never send code the user has not seen.
4. Do not write, rewrite or "improve" the price-volume-mix, variance or ranking logic. Do not change parameters unless the user asks. The programs reject unexpected values.
5. These files run the approved programs saved in the Viya project folder. If the output says the approved version was **not confirmed**, report that and stop; do not try another way to run the analysis.
6. Read the result from the SAS listing and log. Report only numbers that SAS returned. Use the labels SAS uses: comparator = **synthetic budget**.

## How to explain results

- If the output shows `Overall validation gate: FAIL`, report the failed checks and **do not interpret the numbers**.
- Price, volume and mix effects are an order-dependent arithmetic split (volume, then mix, then price). They are **not causes**.
- Prices marked `ASSIGNED` are conventions for new, exited or zero-quantity products. Never call them observed prices.
- Signed category shares can exceed 100% when other categories offset.
- Say that the data is synthetic. Never present the figures as Kaiser Permanente results.

## Optional exploratory query

You may draft a **simple** PROC SQL summary if the user asks. Show it, wait for approval, and afterwards compare it with the validated table `KPRX.VAR_CATEGORY`. The reference version is `demo/approved/scene1_optional_category_summary.sas`.
