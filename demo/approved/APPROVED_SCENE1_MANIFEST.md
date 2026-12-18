# Approved Scene 1 Investigation: Version Manifest

**Status:** Validated by Claude Code on December 17, 2026. **Finance assumptions approved by Jeff Hunt on December 18, 2026**: the synthetic budget rates and comparator definition (`KP_RX_DATA_DICTIONARY.md` section 4), and the fixed-order price-volume-mix rules with their entrant/exit/zero-quantity conventions and ASSIGNED price labels. Basis: no pharmacy finance expert was available, so approval relied on a check against public drug-trend sources ([`demo/BUDGET_ASSUMPTION_CHECK.md`](../BUDGET_ASSUMPTION_CHECK.md)). The rates are illustrative, not KP rates.

## How Scene 1 runs

The approved programs are **saved in the Viya project folder**, the Git clone at `/mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-forecasting`. Each live call file in this folder tells SAS to load the investigation from there and run one step. Scene 2 opens the same files in SAS Studio, so both scenes use one saved program.

Before it runs, the coordinator compares each program on disk with the approved list in [`approved_versions.txt`](approved_versions.txt):
- **They match:** the output title says `Approved code version: KPRX Scene 1 v1.0 (tested 2026-12-17) (CONFIRMED)`.
- **Any program differs, or the list is missing:** the investigation **refuses to run**. It prints which file differs and nothing else.

The comparison ignores line endings and indentation, so a Windows-edited copy still matches. Any other change, even one added statement, is rejected (tested; see `KP_RX_TEST_RESULTS.md` §4.1).

The check covers the files on disk when the coordinator is loaded. Scene 2 deliberately loads a modified copy afterwards and tests it with its own regression harness.

## Approved programs

| File | Content digest (MD5 chain, see list) | Lines |
|---|---|---:|
| `sas/kp_rx_setup.sas` | `640FCFA5CD808D629F4F241EAD817C37` | 174 |
| `sas/run_spending_investigation.sas` (coordinator) | `D0EAAB1E3EEA3E87832FC1381B6278E4` | 229 |
| `sas/calculate_variances.sas` (Scene 2 edit target) | `4D027FADBBAA7EF84D5C7C198F96D8E2` | 137 |
| `sas/analyze_spending_drivers.sas` (PVM) | `985F149E07B0C52D1179777993CFEF38` | 318 |
| `sas/identify_drug_contributors.sas` | `A4928A649D7EEED24D6043094FBEFE71` | 143 |

These were computed in SAS from Git commit `eb34ce907e1ff89a226e8dd68798a495db31a857`. The full build at commit `98c8a6f` confirmed them. On 2026-12-18 the GitHub repo was renamed (typo fix: `kp-fin-rx-forecasting`). That changed one comment line in `run_spending_investigation.sas`, so its digest was recomputed with a local copy of the same MD5-chain calculation. That copy reproduced all five SAS digests exactly before the edit. No program logic changed. On 2026-12-18 SAS confirmed the new digest: all three Scene 1 call files reported CONFIRMED when run from the Viya clone at commit `ca4a652`.

## Approved parameters

| Parameter | Value | Allowed values (enforced by the program) |
|---|---|---|
| `month` | `2026-11` | `YYYY-MM` |
| `comparator` | `budget` | `budget` only |
| `category` | `GLP1` in step 3 (`AUTO` picks rank 1) | a category code, or `AUTO` |
| `top_n` | `10` | 1-99 |
| `step` | `VARIANCE`, `PVM`, `ALL` | those three |
| tolerance | 0.005 USD | — |

## Live call files

| Step | File | Status |
|---|---|---|
| 1 | `rx_budget_variance.sas` | ✅ run from the Viya clone Dec 18: CONFIRMED, gate PASS |
| 2 | `rx_price_volume_mix.sas` | ✅ same |
| 3 | `rx_drug_contributors.sas` | ✅ same (17/17 checks) |
| optional | `rx_category_summary_reference.sas` | ✅ reads the data tables directly; tested Dec 17 |

On 2026-12-18 these files were renamed from `scene1_step1_variance.sas`, `scene1_step2_pvm.sas`, `scene1_step3_contributors.sas` and `scene1_optional_category_summary.sas` so the demo shows realistic program names. Only the file names and the first comment line changed. The call files are not in the approved list, so the digests above are unchanged. The Dec 17–18 tests in the table were run under the old names.

Claude Code only reads the Viya `@repos` folder through SAS; it never edits it or runs Git there.

Known-good outputs are in `demo/results/` (`var_*.csv`, `pvm_*.csv`, `contrib_ndc.csv`, `inv_checks.csv`).

## Change rule

Changing any approved program requires all of the following:
1. rerun the full build (submit `sas/run_full_build_job.sas`) and confirm the overall status is PASS
2. recompute the digests with `%kprx_verify_approved(mode=PRINT)` and update `approved_versions.txt` and this table
3. get Jeff's approval again
4. pull in SAS Studio
