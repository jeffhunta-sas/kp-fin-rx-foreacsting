# Scene 2 Prompts: SAS Viya Copilot (SAS Studio)

**Status:** **Not tested.** Claude Code cannot open the Viya Copilot panel. Before the demo, Jeff must confirm which of these actions the installed release supports: explain code, suggest an edit, insert or replace code.

**Program to open:** `sas/calculate_variances.sas`, the step-1 routine that the approved Scene 1 coordinator calls, with `sas/run_spending_investigation.sas` as context. Open it from the Viya Git clone (`@repos/kp-fin-rx-forecasting/sas/`). That copy is the code Scene 1 ran: Scene 1's output title shows `(CONFIRMED)` only when these files match the approved versions in `demo/approved/approved_versions.txt`.

---

## Prompt 1: explain (about 3 minutes)

Open `run_spending_investigation.sas`, then ask:

```
Explain what this program does with the actual and budget drug records: how it computes total and category variance,
how it attributes volume, mix and price, and what happens with zero quantities, new or discontinued products, and failed reconciliations.
```

**Check the answer against the code.** A correct explanation mentions:
- the fixed order volume → mix → price and the three formulas
- that entrant and exit prices are assigned by convention and flagged, not observed
- that zero total quantity, mixed units, missing prices or duplicate keys make a category non-decomposable or the run FAIL
- that a FAIL gate prints only the failed checks

Correct the explanation on screen if it gets any of these wrong.

## Prompt 2: controlled enhancement (about 3 minutes)

Open `calculate_variances.sas`, then ask:

```
Add a column category_pct_of_total_variance to the category output: 100 times the category dollar_variance divided by the total dollar_variance.
Only calculate it when the absolute total variance is greater than 0.005 dollars; otherwise set it to missing and add a status column saying NOT_APPLICABLE_ZERO_TOTAL.
Keep it signed, so shares can be negative or above 100 when categories offset. Do not change any existing calculation.
```

**Review before accepting:**
- Only additions; no existing line changed.
- It divides by the **total dollar variance**, not by the budget. Budget is what `pct_variance` uses.
- There is a zero-total branch.

## Prompt 3: test the change (about 3 minutes)

Save the edited file to a **new name**, for example `calculate_variances_copilot.sas`, so the approved original stays intact. Then run in SAS Studio:

```sas
%let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-forecasting/sas;
%let kprx_s2_patch = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-forecasting/sas/calculate_variances_copilot.sas;
%include "&kprx_src/kp_rx_setup.sas";
%kprx_include(validate_scene2_enhancement.sas)
```

**Expected:** 14 tests PASS, including original outputs unchanged (PROC COMPARE), shares adding to 100, the 150% / −50% fixture, the zero-total fixture and rollback. **Expected shares for Nov 2026:** GLP1 361.78%, ONCO −208.22%, IMMU −82.61%, CARD 55.73%, INSUL −35.23%, RESP 11.54%, BEHV −2.99%.

> The test file name and the column names (`category_pct_of_total_variance`, `pct_of_total_status`) must match what the test looks for. If Copilot chooses other names, rename them during review or tell the audience the test needs the agreed names.

## Prompt 4 (talk track): rollback (about 1 minute)

Show that the original `calculate_variances.sas` is unchanged, using the Git status in SAS Studio. The test's rollback step reloads it and reproduces the original output exactly.

---

## Fallback: Viya Copilot cannot edit reliably

1. Use Prompt 1 (explanation) only, if that works.
2. Open `demo/scene2/calculate_variances_with_pct.sas` and say: **"This is a manually prepared and tested version of the same change. Viya Copilot did not write it."**
3. Run the same test with `kprx_s2_patch` pointing to that file. It passed 14 / 14 on December 17.
