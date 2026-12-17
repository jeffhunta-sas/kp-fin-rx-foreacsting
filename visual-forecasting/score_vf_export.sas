/*============================================================================
  Program : score_vf_export.sas
  Purpose : Score forecasts exported from the SAS Visual Forecasting project
            on exactly the same holdout and metrics as the code reference
            run, so VF results can be added to the comparison table.
  Macro   : %kprx_score_vf(table=, config=, variant=VF, time_var=month,
                           pred_var=PREDICT, origin=48)
              table    : VF forecast output (for example the pipeline's
                         OUTFOR table promoted or saved by the user), with
                         one row per month and the predicted value
              config   : model label A, A2, B ... H
  Inputs  : the VF export table; KPRX.RX_MONTHLY_HISTORY (holdout actuals)
  Outputs : KPRX.S3_VF_METRICS (appended; one row per config scored)
            KPRX.S3_VF_ERRORS  (appended; per month)
  Rules   : Only the 12 months after the origin are scored. The run stops
            with an ERROR if any of those months is missing, so a partial
            or misaligned export cannot be ranked against complete runs.
============================================================================*/

%macro kprx_score_vf(table=, config=, variant=VF, time_var=month, pred_var=PREDICT, origin=48);
  %local n_found omonth;
  %if %sysfunc(prxmatch(/^(A|A2|B|C|D|E|F|G|H)$/, &config)) = 0 %then %do;
    %put ERROR: KPRX: config must be one of A A2 B C D E F G H.; %return;
  %end;
  proc sql noprint;
    select month into :omonth trimmed from kprx.rx_monthly_history where month_index = &origin;
    create table work._vf_sc as
    select "&config" as config length=3, "&variant" as variant length=8, &origin as origin_index,
           h.month format=yymmd7., h.month_index - &origin as horizon,
           v.&pred_var as forecast format=dollar18.2, h.actual_spend as actual format=dollar18.2,
           calculated forecast - h.actual_spend as error format=dollar18.2,
           abs(calculated error) as abs_error format=dollar18.2,
           100 * calculated abs_error / h.actual_spend as ape format=8.4,
           "&table" as source_table length=64
    from kprx.rx_monthly_history as h
         left join &table as v on intnx('month', v.&time_var, 0, 'b') = h.month
    where h.month_index between %eval(&origin + 1) and %eval(&origin + 12);
    select count(forecast) into :n_found trimmed from work._vf_sc;
  quit;
  %if &n_found ne 12 %then %do;
    %put ERROR: KPRX: &table has &n_found of the 12 holdout months after origin &origin.. Not scored.;
    %return;
  %end;
  proc sql;
    create table work._vf_m as
    select config, variant, origin_index, count(*) as n_months,
           mean(ape) as mape format=8.4, mean(abs_error) as mae format=dollar18.2,
           mean(error) as bias format=dollar18.2, max(source_table) as source_table length=64,
           datetime() as scored_dt format=datetime20.
    from work._vf_sc group by config, variant, origin_index;
  quit;
  proc append base=kprx.s3_vf_errors data=work._vf_sc force; run;
  proc append base=kprx.s3_vf_metrics data=work._vf_m force; run;
  title "Visual Forecasting export scored: config &config (&table)";
  proc print data=work._vf_m noobs; run;
  title;
  proc datasets lib=work nolist nowarn; delete _vf_sc _vf_m; quit;
%mend kprx_score_vf;
