/*============================================================================
  Program : validate_scene2_enhancement.sas
  Purpose : Regression test for the Scene 2 enhancement (category percentage
            contribution to total dollar variance). Proves that:
              1. every original variance column is unchanged
              2. PVM and drug contributor outputs are identical
              3. the new percentages match an independent calculation and
                 add to 100 when the total variance is not zero
              4. a known fixture gives the hand-calculated shares
                 (+300 and -100 -> 150% and -50%)
              5. a zero total variance gives missing shares flagged
                 NOT_APPLICABLE_ZERO_TOTAL, and the run still passes
              6. rolling back to the original program restores the
                 original outputs exactly and removes the new column
  Inputs  : KPRX.RX_DRUG_MONTH, KPRX.RX_MONTHLY_HISTORY;
            sas/calculate_variances.sas (original) and
            demo/scene2/calculate_variances_with_pct.sas (enhanced; or the
            file Viya Copilot produced, via macro variable kprx_s2_patch)
  Outputs : KPRX.VALIDATION_SCENE2 one row per test (PASS/FAIL)
            Macro variable KPRX_S2_STATUS = PASS or FAIL
  Usage   : Optionally set kprx_s2_patch to the full path or URL of the
            edited program to test a Copilot-produced version instead of
            the prepared reference patch.
============================================================================*/

%global kprx_s2_status kprx_s2_patch s2_month s2_root;
%let kprx_s2_status = FAIL;
%let s2_month = 2026-11;
%let s2_root = %substr(&kprx_src, 1, %eval(%length(&kprx_src) - 4));   /* strip /sas */
%if %length(&kprx_s2_patch) = 0 %then %do;
  %let kprx_s2_patch = &s2_root/demo/scene2/calculate_variances_with_pct.sas;
%end;

%kprx_include(run_spending_investigation.sas)

%macro _s2_copy(prefix);
  %local t;
  %do t = 1 %to 7;
    %let tbl = %scan(var_total var_category var_checks pvm_category pvm_drug pvm_total contrib_ndc, &t);
    data work.&prefix._&tbl; set work.&tbl; run;
  %end;
%mend _s2_copy;

/*--- Run 1: original program */
ods exclude all;
%kprx_run_investigation(month=&s2_month, comparator=budget, inlib=kprx, outlib=work)
ods exclude none;
%let s2_gate_orig = &kprx_inv_status;
%_s2_copy(o)

/*--- Run 2: enhanced program */
%macro _s2_load(loc);
  %if %index(%lowcase(&loc), https://) = 1 %then %do; filename s2p url "&loc"; %end;
  %else %do; filename s2p "&loc"; %end;
%mend _s2_load;
%_s2_load(&kprx_s2_patch)
%include s2p;
ods exclude all;
%kprx_run_investigation(month=&s2_month, comparator=budget, inlib=kprx, outlib=work)
ods exclude none;
%let s2_gate_enh = &kprx_inv_status;
%_s2_copy(e)

/*--- Run 3: rollback to the original program */
%kprx_include(calculate_variances.sas)
ods exclude all;
%kprx_run_investigation(month=&s2_month, comparator=budget, inlib=kprx, outlib=work)
ods exclude none;
%let s2_gate_rb = &kprx_inv_status;
%_s2_copy(r)

/*--- Comparisons */
%macro _s2_cmp(base, comp, id, desc, dropvars=);
  proc compare base=&base compare=&comp
    %if %length(&dropvars) > 0 %then (drop=&dropvars); noprint;
  run;
  %let rc = &sysinfo;
  data work._s2_t(keep=test_id description expected observed result);
    length test_id $48 description $90 expected observed $40 result $4;
    test_id = "&id"; description = "&desc";
    expected = 'SYSINFO 0 (identical)'; observed = "SYSINFO &rc";
    result = ifc(&rc = 0, 'PASS', 'FAIL');
  run;
  proc append base=work._s2_res data=work._s2_t force; run;
%mend _s2_cmp;

proc datasets lib=work nolist nowarn; delete _s2_res; quit;

data work._s2_t(keep=test_id description expected observed result);
  length test_id $48 description $90 expected observed $40 result $4;
  test_id = 'gates_all_runs';
  description = 'Coordinator gate PASS for original, enhanced and rolled-back runs';
  expected = 'PASS PASS PASS'; observed = "&s2_gate_orig &s2_gate_enh &s2_gate_rb";
  result = ifc(expected = observed, 'PASS', 'FAIL');
run;
proc append base=work._s2_res data=work._s2_t force; run;

%_s2_cmp(work.o_var_category, work.e_var_category, original_category_columns_unchanged,
         Enhanced: all original category columns and rows identical,
         dropvars=category_pct_of_total_variance pct_of_total_status)
%_s2_cmp(work.o_var_total,  work.e_var_total,  total_variance_unchanged, Enhanced: total variance identical)
%_s2_cmp(work.o_pvm_category, work.e_pvm_category, pvm_category_unchanged, Enhanced: category PVM identical)
%_s2_cmp(work.o_pvm_drug,   work.e_pvm_drug,   pvm_drug_unchanged, Enhanced: drug PVM identical)
%_s2_cmp(work.o_pvm_total,  work.e_pvm_total,  pvm_total_unchanged, Enhanced: report PVM total identical)
%_s2_cmp(work.o_contrib_ndc, work.e_contrib_ndc, contributors_unchanged, Enhanced: drug contributor ranks identical)
%_s2_cmp(work.o_var_category, work.r_var_category, rollback_category_identical, Rollback: category output identical to original)
%_s2_cmp(work.o_pvm_drug,   work.r_pvm_drug,   rollback_pvm_identical, Rollback: drug PVM identical to original)

proc sql;
  create table work._s2_t as
  select 'pct_matches_independent_calc' as test_id length=48,
         'Enhanced: pct = 100 x category variance / total (independent SQL), max abs diff' as description length=90,
         '<= 1e-9' as expected length=40,
         put(max(abs(c.category_pct_of_total_variance - 100 * c.dollar_variance / t.dollar_variance)), best12.)
           as observed length=40,
         ifc(max(abs(c.category_pct_of_total_variance - 100 * c.dollar_variance / t.dollar_variance)) <= 1e-9,
             'PASS', 'FAIL') as result length=4
  from work.e_var_category as c, work.e_var_total as t
  union all
  select 'pct_sum_to_100', 'Enhanced: category shares add to 100 for a nonzero total',
         '100', put(sum(category_pct_of_total_variance), best12.),
         ifc(abs(sum(category_pct_of_total_variance) - 100) <= 1e-9, 'PASS', 'FAIL')
  from work.e_var_category
  union all
  select 'rollback_removes_new_column', 'Rollback: category_pct_of_total_variance no longer present',
         '0', put(count(*), best12.), ifc(count(*) = 0, 'PASS', 'FAIL')
  from dictionary.columns
  where libname = 'WORK' and memname = 'R_VAR_CATEGORY' and upcase(name) = 'CATEGORY_PCT_OF_TOTAL_VARIANCE';
quit;
proc append base=work._s2_res data=work._s2_t force; run;

/*--- Fixtures: known shares and zero total (enhanced program) */
%include s2p;
data work.rx_drug_month;
  infile datalines dlm='|' dsd truncover;
  length scenario $8 month_key $7 category_code $5 category $40 gpi14 $14 ndc $11 unit $6 sc $1;
  input m sc $ category_code $ ndc $ quantity spend;
  scenario = ifc(sc = 'b', 'budget', 'actual');
  month = mdy(m, 1, 2031); month_key = put(month, yymmd7.);
  category = cats('Fixture ', category_code); gpi14 = cats('FX', ndc); unit = 'RX30';
  format month yymmd7.;
  drop sc m;
datalines;
1|b|X|A|100|1000
1|a|X|A|130|1300
1|b|Y|C|100|1000
1|a|Y|C|90|900
2|b|X|A|100|1000
2|a|X|A|150|1500
2|b|Y|C|100|1000
2|a|Y|C|50|500
;
run;

%kprx_calc_variances(month=2031-01, comparator=budget, inlib=work, outlib=work, out=s2a)
%let s2_stat_a = &kprx_var_status;
%kprx_calc_variances(month=2031-02, comparator=budget, inlib=work, outlib=work, out=s2b)
%let s2_stat_b = &kprx_var_status;

proc sql;
  create table work._s2_t as
  select 'fixture_known_shares' as test_id length=48,
         'Fixture +300 / -100: X = 150%, Y = -50% (signed, can exceed 100)' as description length=90,
         'X=150 Y=-50 PASS' as expected length=40,
         catx(' ', cats('X=', put(sum((category_code = 'X') * category_pct_of_total_variance), best8.)),
                   cats('Y=', put(sum((category_code = 'Y') * category_pct_of_total_variance), best8.)),
                   "&s2_stat_a") as observed length=40,
         ifc(abs(sum((category_code = 'X') * category_pct_of_total_variance) - 150) <= 1e-9
             and abs(sum((category_code = 'Y') * category_pct_of_total_variance) + 50) <= 1e-9
             and "&s2_stat_a" = 'PASS', 'PASS', 'FAIL') as result length=4
  from work.s2a_category
  union all
  select 'fixture_zero_total', 'Fixture +500 / -500: shares missing, flagged NOT_APPLICABLE_ZERO_TOTAL, run PASS',
         '0 defined, 2 flagged, PASS',
         catx(' ', put(n(category_pct_of_total_variance), best4.), 'defined,',
              put(sum(pct_of_total_status = 'NOT_APPLICABLE_ZERO_TOTAL'), best4.), 'flagged,', "&s2_stat_b"),
         ifc(n(category_pct_of_total_variance) = 0
             and sum(pct_of_total_status = 'NOT_APPLICABLE_ZERO_TOTAL') = 2
             and "&s2_stat_b" = 'PASS', 'PASS', 'FAIL')
  from work.s2b_category;
quit;
proc append base=work._s2_res data=work._s2_t force; run;

/* Leave the session with the ORIGINAL approved routine loaded */
%kprx_include(calculate_variances.sas)

data kprx.validation_scene2;
  length run_datetime $20 patch_source code_source $200;
  set work._s2_res;
  run_datetime = put(datetime(), datetime20.);
  patch_source = symget('kprx_s2_patch');
  code_source = symget('kprx_src');
run;

proc sql noprint;
  select ifc(sum(result ne 'PASS') = 0, 'PASS', 'FAIL') into :kprx_s2_status trimmed
  from kprx.validation_scene2;
quit;

title1 "validate_scene2_enhancement.sas: overall &kprx_s2_status";
proc print data=kprx.validation_scene2 noobs; var test_id expected observed result; run;
title2 'Enhanced category output (canonical data)';
proc print data=work.e_var_category noobs;
  var rank_abs category_code dollar_variance pct_variance category_pct_of_total_variance pct_of_total_status;
run;
title;

proc datasets lib=work nolist nowarn;
  delete _s2_: o_: e_: r_: s2a_: s2b_: rx_drug_month var_: pvm_: contrib_: inv_:;
quit;
%put NOTE: KPRX: validate_scene2_enhancement finished. Status=&kprx_s2_status;
