/*============================================================================
  Program : run_spending_investigation.sas
  Purpose : Approved Scene 1 coordinator. Runs the validated routines in a
            fixed order for one month and comparator, checks every result,
            and only prints an interpretation when all checks pass.
              1. total and category variance   (calculate_variances.sas)
              2. price-volume-mix by category   (analyze_spending_drivers.sas)
              3. GPI-14 / NDC contributors      (identify_drug_contributors.sas)
              4. cross-program and cross-scene reconciliation
  Macro   : %kprx_run_investigation(month=2026-11, comparator=budget,
                                    category=AUTO, top_n=10, step=ALL)
            step = ALL      run everything (default)
                   VARIANCE stop after step 1 (live demo: first question)
                   PVM      stop after step 2
            category = AUTO picks the category with the largest absolute
                       dollar variance; or give a code such as GLP1.
  Inputs  : &inlib..RX_DRUG_MONTH, &inlib..RX_MONTHLY_HISTORY (default KPRX; from
            generate_pharmacy_data.sas)
  Outputs : (outlib default KPRX) &outlib..VAR_*, &outlib..PVM_*, &outlib..CONTRIB_* (see each routine)
            &outlib..INV_CHECKS   all checks from this run
            &outlib..INV_STATUS   one row: parameters, statuses, overall gate
            &outlib..INV_RUN_LOG  appended history of runs
  Usage   : %let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-foreacsting/sas;
            %include "&kprx_src/kp_rx_setup.sas";
            %kprx_include(run_spending_investigation.sas)
            %kprx_run_investigation(month=2026-11, comparator=budget)
            (kprx_src may also be a pinned GitHub raw URL prefix ending in /sas)
  Version : When this file is loaded it checks that the five Scene 1
            programs match demo/approved/approved_versions.txt. If they do
            not, the investigation refuses to run (require_approved=YES).
  Notes   : Synthetic data only. PVM components are order-dependent
            arithmetic attribution (volume, then mix, then price), not
            causes. Conventionally assigned prices are never shown as
            observed. If the gate is FAIL, no explanation is printed.
============================================================================*/

/* Confirm the programs on disk are the approved, tested version */
%kprx_verify_approved()

/* Load the validated routines (open code, so each file is compiled before use) */
%kprx_include(calculate_variances.sas)
%kprx_include(analyze_spending_drivers.sas)
%kprx_include(identify_drug_contributors.sas)

%macro kprx_run_investigation(month=2026-11, comparator=budget, category=AUTO,
                              top_n=10, step=ALL, inlib=kprx, outlib=kprx,
                              tol=0.005, require_approved=YES);
  %global kprx_inv_status kprx_inv_category kprx_var_status kprx_pvm_status kprx_contrib_status;
  %local mdt run_ts selcat;
  %let kprx_inv_status = FAIL;
  %let step = %upcase(&step);
  %let category = %upcase(&category);

  /*--- Parameter guards (no free text reaches code or paths) */
  %if %sysfunc(prxmatch(/^\d{4}-(0[1-9]|1[0-2])$/, &month)) = 0 %then %do;
    %put ERROR: KPRX: month must be YYYY-MM. Received: &month; %return;
  %end;
  %if &comparator ne budget %then %do;
    %put ERROR: KPRX: only comparator=budget is approved for this demo. Received: &comparator; %return;
  %end;
  %if %sysfunc(prxmatch(/^(ALL|VARIANCE|PVM)$/, &step)) = 0 %then %do;
    %put ERROR: KPRX: step must be ALL, VARIANCE or PVM. Received: &step; %return;
  %end;
  %if %sysfunc(prxmatch(/^[1-9]\d?$/, &top_n)) = 0 %then %do;
    %put ERROR: KPRX: top_n must be a whole number from 1 to 99. Received: &top_n; %return;
  %end;
  %let mdt = %sysfunc(inputn(&month.-01, yymmdd10.));
  %let run_ts = %sysfunc(datetime(), datetime20.);

  /*--- Approved-version gate */
  %if %upcase(&require_approved) = YES and &kprx_approved_status ne CONFIRMED %then %do;
    title1 'KP Rx synthetic demo: investigation NOT run';
    title2 'The programs do not match the approved, tested version (see version check below).';
    proc print data=work.kprx_version_check noobs; run;
    title;
    %put ERROR: KPRX: investigation refused because the approved version was not confirmed.;
    %return;
  %end;

  %let kprx_pvm_status = NOT_RUN;
  %let kprx_contrib_status = NOT_RUN;
  %let selcat = ;

  /*--- Step 1: variance */
  %kprx_calc_variances(month=&month, comparator=&comparator, inlib=&inlib,
                        outlib=&outlib, tol=&tol)
  data work._inv_checks;
    length routine $32 check_name $56 result $4;
    set &outlib..var_checks;
    routine = 'calculate_variances';
  run;

  /*--- Step 2: price-volume-mix */
  %if &step ne VARIANCE and &kprx_var_status = PASS %then %do;
    %kprx_pvm(month=&month, comparator=&comparator, inlib=&inlib, outlib=&outlib,
              tol=&tol)
    data work._inv_checks;
      set work._inv_checks &outlib..pvm_checks(in=p);
      if p then routine = 'analyze_spending_drivers';
    run;

    /* Cross-program: PVM category spend equals variance category spend */
    proc sql;
      create table work._inv_x as
      select 'pvm_category_spend_equals_variance_routine' as check_name length=56,
             max(abs(a.comparator_spend - b.comparator_spend) + abs(a.actual_spend - b.actual_spend))
               as abs_difference, &tol as tolerance
      from &outlib..var_category as a inner join &outlib..pvm_category as b
           on a.category_code = b.category_code;
    quit;
    data work._inv_checks;
      set work._inv_checks work._inv_x(in=x);
      if x then do; routine = 'coordinator'; result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); end;
    run;
  %end;

  /*--- Cross-scene: this month's actual total equals the Scene 3 target */
  proc sql;
    create table work._inv_s3 as
    select 'actual_total_equals_scene3_history_target' as check_name length=56,
           abs(t.actual_spend - coalesce(h.actual_spend, -1)) as abs_difference,
           &tol as tolerance
    from &outlib..var_total as t left join &inlib..rx_monthly_history as h
         on h.month = &mdt;
  quit;
  data work._inv_checks;
    set work._inv_checks work._inv_s3(in=x);
    if x then do; routine = 'coordinator'; result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); end;
  run;

  /*--- Step 3: contributors for the selected category */
  %if &step = ALL and &kprx_var_status = PASS and &kprx_pvm_status ne FAIL %then %do;
    %if &category = AUTO %then %do;
      proc sql noprint;
        select category_code into :selcat trimmed from &outlib..var_category where rank_abs = 1;
      quit;
    %end;
    %else %do;
      proc sql noprint;
        select category_code into :selcat trimmed from &outlib..var_category
        where category_code = "&category";
      quit;
      %if %length(&selcat) = 0 %then %do;
        %put ERROR: KPRX: category &category has no rows for &month..;
      %end;
    %end;
    %if %length(&selcat) > 0 %then %do;
      %kprx_drug_contributors(category=&selcat, top_n=&top_n, pvmlib=&outlib,
                              outlib=&outlib, tol=&tol)
      data work._inv_checks;
        set work._inv_checks &outlib..contrib_checks(in=c);
        if c then routine = 'identify_drug_contributors';
      run;
    %end;
  %end;
  %let kprx_inv_category = &selcat;

  /*--- Overall gate */
  data &outlib..inv_checks;
    set work._inv_checks;
    length month_key $7;
    month_key = "&month";
  run;
  proc sql noprint;
    select ifc(sum(result = 'FAIL') = 0, 'PASS', 'FAIL') into :kprx_inv_status trimmed
    from &outlib..inv_checks;
  quit;
  %if &kprx_var_status = FAIL %then %let kprx_inv_status = FAIL;
  %if &step ne VARIANCE and &kprx_pvm_status = FAIL %then %let kprx_inv_status = FAIL;
  %if &step = ALL and &kprx_contrib_status ne PASS %then %let kprx_inv_status = FAIL;

  data &outlib..inv_status;
    length run_datetime $20 month_key $7 comparator $16 step $8 category $5
           variance_status pvm_status contrib_status overall_gate $24 code_source $200
           approved_version $40 approved_status $16;
    run_datetime = "&run_ts"; month_key = "&month"; comparator = "&comparator";
    approved_version = "&kprx_approved_label"; approved_status = "&kprx_approved_status";
    step = "&step"; category = "&selcat";
    variance_status = "&kprx_var_status"; pvm_status = "&kprx_pvm_status";
    contrib_status = "&kprx_contrib_status"; overall_gate = "&kprx_inv_status";
    code_source = symget('kprx_src');
  run;
  proc append base=&outlib..inv_run_log data=&outlib..inv_status force; run;

  /*--- Report */
  title1 "KP Rx synthetic demo: actual vs &comparator, &month (step=&step)";
  title2 "Overall validation gate: &kprx_inv_status   |   Approved code version: &kprx_approved_label (&kprx_approved_status)";
  %if &kprx_inv_status = FAIL %then %do;
    title3 'VALIDATION FAILED: results must not be interpreted. Failed checks below.';
    proc print data=&outlib..inv_checks noobs; where result = 'FAIL'; run;
    %put ERROR: KPRX: investigation gate FAIL. Do not interpret results.;
  %end;
  %else %do;
    title3 'Total variance';
    proc print data=&outlib..var_total noobs label;
      var comparator_spend actual_spend dollar_variance pct_variance;
    run;
    title3 'Category variance (ranked by absolute dollars)';
    proc print data=&outlib..var_category noobs;
      var rank_abs category_code category comparator_spend actual_spend dollar_variance pct_variance direction;
    run;
    %if &step ne VARIANCE %then %do;
      title3 'Price-volume-mix by category (fixed order: volume, mix, price)';
      proc print data=&outlib..pvm_category noobs;
        var category_code pvm_status delta volume_effect mix_effect price_effect recon_diff;
      run;
      title3 'Report total (sum of category components)';
      proc print data=&outlib..pvm_total noobs;
        var total_delta decomposed_delta non_decomposed_delta volume_effect mix_effect price_effect;
      run;
      title3 'PVM exceptions and conventions (assigned prices are NOT observed)';
      proc print data=&outlib..pvm_exc_summary noobs; run;
    %end;
    %if &step = ALL %then %do;
      title3 "Top &top_n NDC contributors in category &selcat";
      proc print data=&outlib..contrib_ndc noobs;
        where in_top_n = 1;
        var rank_delta ndc gpi14 drug_label q0 q1 p0 p0_source p1 p1_source delta
            volume_effect mix_effect price_effect;
      run;
    %end;
    title3 'Checks';
    proc print data=&outlib..inv_checks noobs; var routine check_name abs_difference tolerance result; run;
  %end;
  title;

  proc datasets lib=work nolist; delete _inv_:; quit;
  %put NOTE: KPRX: investigation finished. Gate=&kprx_inv_status Category=&selcat;
%mend kprx_run_investigation;
