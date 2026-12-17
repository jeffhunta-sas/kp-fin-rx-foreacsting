/*============================================================================
  Program : validate_demo_data.sas
  Purpose : Data acceptance tests for the canonical synthetic scenario:
            rerun determinism, schema, keys, ranges, arithmetic, units,
            lineage (drug -> category -> month) and the cross-scene
            actual-spend contract (Scene 1 drug rows = Scene 3 target).
  Inputs  : KPRX.RX_* tables from generate_pharmacy_data.sas.
            The generator is re-run twice into WORK for the determinism test.
  Outputs : KPRX.VALIDATION_DATA      one row per test (PASS/FAIL)
            KPRX.RECON_SCENE1_SCENE3  per-month actual-spend reconciliation
            Macro variable KPRX_DATA_STATUS = PASS or FAIL
============================================================================*/

%global kprx_data_status kprx_gen_outlib vd_cmp_runs vd_cmp_kprx;
%let kprx_data_status = FAIL;

/*--- 1. Determinism: two fresh runs into WORK, compared with each other and KPRX */
%let kprx_gen_outlib = work;
%kprx_include(generate_pharmacy_data.sas)
data work._vd_digest_run1; set work.rx_gen_digest; run;
data work._vd_dm_run1; set work.rx_drug_month; run;
%kprx_include(generate_pharmacy_data.sas)
data work._vd_digest_run2; set work.rx_gen_digest; run;
%let kprx_gen_outlib = kprx;

proc compare base=work._vd_dm_run1 compare=work.rx_drug_month noprint; run;
%let vd_cmp_runs = &sysinfo;
proc compare base=kprx.rx_drug_month compare=work.rx_drug_month noprint; run;
%let vd_cmp_kprx = &sysinfo;

data work._vd_r1(keep=test_id description expected observed result);
  length test_id $48 description $90 expected observed $64 result $4;
  merge work._vd_digest_run1(rename=(md5_digest=d1 n_rows=n1 sum_check=s1))
        work._vd_digest_run2(rename=(md5_digest=d2 n_rows=n2 sum_check=s2))
        kprx.rx_gen_digest(rename=(md5_digest=d3 n_rows=n3 sum_check=s3));
  by table_name;
  test_id = cats('determinism_', table_name);
  description = 'MD5 digest, row count and value sum identical across two reruns and the stored KPRX copy';
  expected = d3; observed = catx(' ', d1, d2);
  result = ifc(d1 = d2 and d2 = d3 and n1 = n2 and n2 = n3 and s1 = s2 and s2 = s3, 'PASS', 'FAIL');
  output;
  if _n_ = 1 then do;
    test_id = 'determinism_proc_compare';
    description = 'PROC COMPARE of RX_DRUG_MONTH: rerun vs rerun and rerun vs KPRX (SYSINFO 0 = identical)';
    expected = '0 0'; observed = "&vd_cmp_runs &vd_cmp_kprx";
    result = ifc(&vd_cmp_runs = 0 and &vd_cmp_kprx = 0, 'PASS', 'FAIL');
    output;
  end;
run;

/*--- 2. Structure, keys, ranges and arithmetic on KPRX */
proc sql noprint;
  create table work._vd_r2 as
  select 'unique_scenario_month_ndc' as test_id length=48,
         'No duplicate scenario x month x NDC keys' as description length=90,
         '0' as expected length=64,
         put(count(*) - (select count(*) from (select distinct scenario, month, ndc from kprx.rx_drug_month)), best12. -l)
           as observed length=64
  from kprx.rx_drug_month
  union all
  select 'actual_month_range', 'Actual rows cover 60 months, 2021-12 to 2026-11',
         '60 2021-12 2026-11',
         catx(' ', count(distinct month), put(min(month), yymmd7.), put(max(month), yymmd7.))
  from kprx.rx_drug_month where scenario = 'actual'
  union all
  select 'budget_month_range', 'Budget rows cover 12 months, 2026-01 to 2026-12',
         '12 2026-01 2026-12',
         catx(' ', count(distinct month), put(min(month), yymmd7.), put(max(month), yymmd7.))
  from kprx.rx_drug_month where scenario = 'budget'
  union all
  select 'no_missing_or_negative', 'Quantity and spend never missing or negative',
         '0', put(sum(missing(quantity) or missing(spend) or quantity < 0 or spend < 0), best12. -l)
  from kprx.rx_drug_month
  union all
  select 'spend_equals_quantity_x_price', 'For quantity > 0, |spend - quantity x unit_price| <= 0.005',
         '0', put(sum(quantity > 0 and abs(spend - quantity * unit_price) > 0.005), best12. -l)
  from kprx.rx_drug_month
  union all
  select 'zero_quantity_rows_consistent', 'Quantity 0 rows have spend 0 and missing unit price',
         '0', put(sum(quantity = 0 and (spend ne 0 or not missing(unit_price))), best12. -l)
  from kprx.rx_drug_month
  union all
  select 'one_unit_per_category', 'Every category uses a single dispensing unit',
         '0', put(sum(n_units > 1), best12. -l)
  from (select category_code, count(distinct unit) as n_units from kprx.rx_drug_month group by category_code)
  union all
  select 'synthetic_identifiers', 'All GPI-14 start with 00 and all NDCs with labeler 00000',
         '0', put(sum(substr(gpi14, 1, 2) ne '00' or substr(ndc, 1, 5) ne '00000'), best12. -l)
  from kprx.rx_drug_month
  union all
  select 'ndc_in_drug_master', 'Every NDC in RX_DRUG_MONTH exists in RX_DRUG_MASTER',
         '0', put(count(distinct ndc), best12. -l)
  from kprx.rx_drug_month where ndc not in (select ndc from kprx.rx_drug_master)
  union all
  select 'budget_uses_only_dec2025_products', 'Budgeted NDCs = NDCs dispensed in Dec 2025 (no hindsight)',
         '0', put(count(*), best12. -l)
  from (select distinct ndc from kprx.rx_drug_month where scenario = 'budget'
        except
        select ndc from kprx.rx_drug_month where scenario = 'actual' and month = '01DEC2025'd and quantity > 0)
  union all
  select 'member_shares_sum_to_one', 'LOB shares (with reference) and age shares each sum to 1 (+/-1e-9)',
         '0', put(sum(abs(share_lob_commercial + share_lob_medicare + share_lob_medicaid + share_lob_exchange - 1) > 1e-9
                     or abs(share_age_0_17 + share_age_18_44 + share_age_45_64 + share_age_65p - 1) > 1e-9
                     or abs(share_female + share_male - 1) > 1e-9), best12. -l)
  from kprx.rx_member_month
  union all
  select 'history_60_months', 'Scene 3 history has 60 consecutive months and positive spend',
         '60 0', catx(' ', count(*), sum(actual_spend <= 0 or missing(actual_spend)))
  from kprx.rx_monthly_history;
quit;
data work._vd_r2;
  set work._vd_r2;
  length result $4;
  result = ifc(strip(expected) = strip(observed), 'PASS', 'FAIL');
run;

/*--- 3. Lineage: drug -> category -> month, and Scene 1 = Scene 3 per month */
proc sql;
  create table work._vd_cat as
  select month, category_code, sum(spend) as cat_spend
  from kprx.rx_drug_month where scenario = 'actual' group by month, category_code;
  create table kprx.recon_scene1_scene3 as
  select h.month, h.month_key, h.actual_spend as scene3_target format=dollar18.2,
         d.drug_sum format=dollar18.2, c.cat_sum format=dollar18.2,
         d.n_rows as n_drug_rows,
         abs(h.actual_spend - d.drug_sum) + abs(d.drug_sum - c.cat_sum) as abs_difference,
         0.005 as tolerance,
         'USD; all synthetic outpatient drug rows; no returns/adjustments; row spend rounded to cents'
           as scope_rule length=100,
         h.source_version,
         ifc(calculated abs_difference <= 0.005, 'PASS', 'FAIL') as result length=4
  from kprx.rx_monthly_history as h
       left join (select month, sum(spend) as drug_sum, count(*) as n_rows
                  from kprx.rx_drug_month where scenario = 'actual' group by month) as d
         on h.month = d.month
       left join (select month, sum(cat_spend) as cat_sum from work._vd_cat group by month) as c
         on h.month = c.month
  order by h.month;

  create table work._vd_r3 as
  select 'scene1_scene3_actual_reconciliation' as test_id length=48,
         'Every month: Scene 3 target = sum of categories = sum of drug rows (tolerance 0.005)'
           as description length=90,
         '60 PASS' as expected length=64,
         catx(' ', count(*), ifc(sum(result = 'FAIL') = 0 and count(*) = 60, 'PASS', 'FAIL')) as observed length=64,
         ifc(calculated observed = '60 PASS', 'PASS', 'FAIL') as result length=4
  from kprx.recon_scene1_scene3;
quit;

/*--- Results */
data kprx.validation_data;
  length run_datetime $20 code_source $200;
  set work._vd_r1 work._vd_r2 work._vd_r3;
  run_datetime = put(datetime(), datetime20.);
  code_source = symget('kprx_src');
run;

proc sql noprint;
  select ifc(sum(result ne 'PASS') = 0, 'PASS', 'FAIL') into :kprx_data_status trimmed
  from kprx.validation_data;
quit;

title1 "validate_demo_data.sas: overall &kprx_data_status";
proc print data=kprx.validation_data noobs; var test_id expected observed result; run;
title;

proc datasets lib=work nolist nowarn;
  delete _vd_: rx_category rx_drug_master rx_member_month rx_drug_month rx_monthly_history rx_gen_digest;
quit;
%put NOTE: KPRX: validate_demo_data finished. Status=&kprx_data_status;
