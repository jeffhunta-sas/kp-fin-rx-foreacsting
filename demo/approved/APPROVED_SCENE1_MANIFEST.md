# Approved Scene 1 Investigation: Version Manifest

**Status:** Validated by Claude Code on December 17, 2026. **Jeff's approval is still pending.** Approval covers the finance assumptions, the comparator definition and the code.

**Pinned code version:** Git commit `156ccd071551ef2cd22ce186ae6d3612829637c6`, branch `claude/kp-rx-build`, repo `jeffhunta-sas/kp-fin-rx-foreacsting`.

The three live call files in this folder load the programs below from that exact commit, so the code that runs in Scene 1 cannot drift from what was tested. Scene 2 opens the same files in SAS Studio from the Viya Git clone after that commit is pulled there.

## Programs and hashes

The Git blob ID is what `git ls-tree` and GitHub show for each file. The SHA-256 is of the file as stored in Git (LF line endings).

| File | Git blob ID | SHA-256 |
|---|---|---|
| `sas/kp_rx_setup.sas` | `7ec177d53d0fd9f1fb182d1c61b87727d8f5a165` | `8b77b44d41cf122477f430af1330daeb97a3c933a3e16598d681564dd4cf6cfb` |
| `sas/run_spending_investigation.sas` (coordinator) | `98ccf532ffb3a6fd4969367835d3423368cb3962` | `7f6e30c806d79d2171110a062abc6b455ea93597904235cbb6971daa78387c47` |
| `sas/calculate_variances.sas` (Scene 2 edit target) | `21aecfe90efd60513a84292da2cfe909334559b1` | `118667d3d812abba0dead036d32e7796b16ce7c9324a0fcbafa7ab94efb4ffbe` |
| `sas/analyze_spending_drivers.sas` (PVM) | `eb544dd0fe5b1e504e8e47eff1aa2f845fdc2426` | `30aebf67ae1303ede358891dd02f1492c7a901be4081cd80a142c6997e553f98` |
| `sas/identify_drug_contributors.sas` | `a16a42a7be4a9e5aef73ed8fa4f93900854b8486` | `34d63a779e8a9408b1e343c57fd58e74be2827327af42cc8358ddabb65195479` |
| `sas/generate_pharmacy_data.sas` (data) | `c5f7b99669393449c1135492f3289878e0077d60` | `72560cfd07c8b5df7515f3a214abf0b3356de164f93e271bc3d61b1e14743034` |
| `demo/scene2/calculate_variances_with_pct.sas` (manual reference patch) | `429d9f34b1023f626c79930148fb09ba847fe2fe` | `2429de6171eab63e21e0cfe26d798432e6e4b92bcc1dc499d8846406feb22c9e` |

To check a copy, run this in the repo or in the Viya clone:

```powershell
git rev-parse 156ccd071551ef2cd22ce186ae6d3612829637c6:sas/run_spending_investigation.sas
```

## Approved parameters

| Parameter | Value | Allowed values (enforced by the program) |
|---|---|---|
| `month` | `2026-11` | `YYYY-MM` |
| `comparator` | `budget` | `budget` only |
| `category` | `GLP1` in step 3 (`AUTO` picks rank 1) | a category code, or `AUTO` |
| `top_n` | `10` | 1-99 |
| `step` | `VARIANCE`, `PVM`, `ALL` | those three |
| tolerance | 0.005 USD | — |

## Live call files (tested through MCP with Claude Code on Dec 17)

| Step | File | Result |
|---|---|---|
| 1 | `scene1_step1_variance.sas` | Gate PASS |
| 2 | `scene1_step2_pvm.sas` | Gate PASS |
| 3 | `scene1_step3_contributors.sas` | Gate PASS |
| optional | `scene1_optional_category_summary.sas` | matches validated routine ($0.00 gaps) |

Known-good outputs for these runs are in `demo/results/` (`var_*.csv`, `pvm_*.csv`, `contrib_ndc.csv`, `inv_checks.csv`).

## Change rule

Any edit to a program above means a new commit. A new commit requires all of the following:
1. rerun `sas/run_full_build.sas` at that commit, and confirm the overall status is PASS
2. update the commit in the three call files
3. update this table
4. get Jeff's approval again
