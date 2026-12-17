/*============================================================================
  Program : calculate_variances.sas  (SCENE 2 ENHANCED VERSION)
  Purpose : Total and category actual-minus-comparator spending variance
            for one month (Scene 1, step 1).
  Macro   : %kprx_calc_variances(month=YYYY-MM, comparator=budget,
                                 inlib=kprx, outlib=kprx, out=var)
  Inputs  : &inlib..RX_DRUG_MONTH (scenario, month, category, spend, ...)
  Outputs : &outlib..&out._TOTAL     one row: comparator/actual spend,
                                     dollar and percent variance
            &outlib..&out._CATEGORY  one row per category, ranked
            &outlib..&out._CHECKS    reconciliation checks (PASS/FAIL)
            Macro variable KPRX_VAR_STATUS = PASS or FAIL
  Method  : dollar_variance = actual_spend - comparator_spend
            pct_variance    = 100 * dollar_variance / comparator_spend
                              (missing when comparator_spend = 0)
            rank_abs        = 1 for the largest absolute dollar variance;
                              ties broken by category_code (stable order)
  Scene 2 : MANUALLY PREPARED REFERENCE PATCH by Claude Code, not generated
            by SAS Viya Copilot. Adds category_pct_of_total_variance and
            pct_of_total_status to &out._CATEGORY, plus one check. All other
            logic is unchanged from sas/calculate_variances.sas.
            New parameter pct_tol (default 0.005 dollars).
  Notes   : Synthetic data only. The comparator is the synthetic drug-level
            budget (scenario = 'budget'); it is not a forecast.
============================================================================*/

%macro kprx_calc_variances(month=, comparator=budget, inlib=kprx, outlib=kprx,
                           out=var, tol=0.005, pct_tol=0.005);
  %global kprx_var_status;
  %local mdt n_comp n_act n_miss;
  %let kprx_var_status = FAIL;

  /* Parameter guard: month must be YYYY-MM, comparator a plain word */
  %if %sysfunc(prxmatch(/^\d{4}-(0[1-9]|1[0-2])$/, &month)) = 0 %then %do;
    %put ERROR: KPRX: month must be YYYY-MM. Received: &month;
    %return;
  %end;
  %if %sysfunc(prxmatch(/^[a-z_]+$/, &comparator)) = 0 %then %do;
    %put ERROR: KPRX: comparator must be a lowercase word. Received: &comparator;
    %return;
  %end;
  %let mdt = %sysfunc(inputn(&month.-01, yymmdd10.));

  proc sql noprint;
    select count(*) into :n_comp trimmed from &inlib..rx_drug_month
      where month = &mdt and scenario = "&comparator";
    select count(*) into :n_act trimmed from &inlib..rx_drug_month
      where month = &mdt and scenario = 'actual';
    select count(*) into :n_miss trimmed from &inlib..rx_drug_month
      where month = &mdt and scenario in ("&comparator", 'actual')
        and (missing(spend) or missing(quantity));
  quit;
  %if &n_comp = 0 or &n_act = 0 %then %do;
    %put ERROR: KPRX: no rows for month &month (comparator rows=&n_comp, actual rows=&n_act).;
    %return;
  %end;

  proc sql;
    create table &outlib..&out._category as
    select "&month" as month_key length=7,
           "&comparator" as comparator length=16,
           category_code, category,
           sum(case when scenario = "&comparator" then spend else 0 end)
             as comparator_spend format=dollar18.2,
           sum(case when scenario = 'actual' then spend else 0 end)
             as actual_spend format=dollar18.2,
           calculated actual_spend - calculated comparator_spend
             as dollar_variance format=dollar18.2,
           case when calculated comparator_spend > 0
                then 100 * calculated dollar_variance / calculated comparator_spend
                else . end as pct_variance format=8.2
    from &inlib..rx_drug_month
    where month = &mdt and scenario in ("&comparator", 'actual')
    group by category_code, category;

    create table &outlib..&out._total as
    select "&month" as month_key length=7,
           "&comparator" as comparator length=16,
           sum(case when scenario = "&comparator" then spend else 0 end)
             as comparator_spend format=dollar18.2,
           sum(case when scenario = 'actual' then spend else 0 end)
             as actual_spend format=dollar18.2,
           calculated actual_spend - calculated comparator_spend
             as dollar_variance format=dollar18.2,
           case when calculated comparator_spend > 0
                then 100 * calculated dollar_variance / calculated comparator_spend
                else . end as pct_variance format=8.2,
           sum(scenario = "&comparator") as n_comparator_rows,
           sum(scenario = 'actual') as n_actual_rows
    from &inlib..rx_drug_month
    where month = &mdt and scenario in ("&comparator", 'actual');
  quit;

  /* Stable ranking: largest absolute variance first, ties by category_code */
  data work._kv_rank;
    set &outlib..&out._category;
    abs_variance = abs(dollar_variance);
  run;
  proc sort data=work._kv_rank; by descending abs_variance category_code; run;
  data &outlib..&out._category;
    set work._kv_rank;
    length direction $5;
    rank_abs  = _n_;
    direction = ifc(dollar_variance > 0, 'OVER', ifc(dollar_variance < 0, 'UNDER', 'EVEN'));
    drop abs_variance;
    label rank_abs = 'Rank by absolute dollar variance (1 = largest)'
          direction = 'Actual above (OVER) or below (UNDER) comparator';
  run;

  /* SCENE 2 ENHANCEMENT: each category's share of the total dollar variance.
     Defined only when |total dollar variance| > &pct_tol; otherwise missing
     and flagged NOT_APPLICABLE_ZERO_TOTAL. Signed: shares add to 100 and a
     category can exceed 100% (or be negative) when categories offset.
     This is not the percent-of-budget variance (pct_variance). */
  data &outlib..&out._category;
    if _n_ = 1 then set &outlib..&out._total(keep=dollar_variance
                        rename=(dollar_variance=_total_variance));
    set &outlib..&out._category;
    length pct_of_total_status $28;
    if abs(_total_variance) > &pct_tol then do;
      category_pct_of_total_variance = 100 * dollar_variance / _total_variance;
      pct_of_total_status = 'DEFINED';
    end;
    else do;
      category_pct_of_total_variance = .;
      pct_of_total_status = 'NOT_APPLICABLE_ZERO_TOTAL';
    end;
    format category_pct_of_total_variance 9.2;
    label category_pct_of_total_variance =
            'Share of total dollar variance, % (signed; can exceed 100 when categories offset)'
          pct_of_total_status = 'DEFINED or NOT_APPLICABLE_ZERO_TOTAL';
    drop _total_variance;
  run;

  /* Reconciliation: categories must add to the total */
  data &outlib..&out._checks(keep=check_name abs_difference tolerance result);
    length check_name $48 result $4;
    set &outlib..&out._total(keep=comparator_spend actual_spend dollar_variance
          rename=(comparator_spend=t_c actual_spend=t_a dollar_variance=t_v));
    do until (eof);
      set &outlib..&out._category(keep=comparator_spend actual_spend dollar_variance)
          end=eof;
      s_c = sum(s_c, comparator_spend);
      s_a = sum(s_a, actual_spend);
      s_v = sum(s_v, dollar_variance);
    end;
    tolerance = &tol;
    check_name = 'category_comparator_sum_equals_total';
    abs_difference = abs(s_c - t_c); result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'category_actual_sum_equals_total';
    abs_difference = abs(s_a - t_a); result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'category_variance_sum_equals_total';
    abs_difference = abs(s_v - t_v); result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'no_missing_spend_or_quantity';
    abs_difference = &n_miss; tolerance = 0;
    result = ifc(abs_difference = 0, 'PASS', 'FAIL'); output;
    stop;
  run;

  /* SCENE 2 ENHANCEMENT check: defined shares add to 100 */
  data work._kv_pct(keep=check_name abs_difference tolerance result);
    length check_name $48 result $4;
    set &outlib..&out._category end=eof;
    s_p = sum(s_p, category_pct_of_total_variance);
    n_def = sum(n_def, pct_of_total_status = 'DEFINED');
    retain s_p n_def;
    if eof then do;
      check_name = 'category_pct_of_total_sums_to_100';
      tolerance = 0.000001;
      if n_def > 0 then abs_difference = abs(s_p - 100);
      else abs_difference = 0;          /* zero-total case: nothing to add */
      result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL');
      output;
    end;
  run;
  proc append base=&outlib..&out._checks data=work._kv_pct force; run;

  proc sql noprint;
    select ifc(sum(result = 'FAIL') = 0, 'PASS', 'FAIL') into :kprx_var_status trimmed
    from &outlib..&out._checks;
  quit;

  proc datasets lib=work nolist; delete _kv_rank _kv_pct; quit;
  %put NOTE: KPRX: variance for &month vs &comparator finished. Status=&kprx_var_status;
%mend kprx_calc_variances;
