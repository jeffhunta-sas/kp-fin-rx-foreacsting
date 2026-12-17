/*============================================================================
  Program : reference_esm_baseline.sas
  Purpose : Scene 3 model A: independent PROC ESM Winters benchmark using
            historical actual spending only, for every forecast origin.
            This is NOT the Scene 1 comparator (Scene 1 uses the synthetic
            drug-level budget).
  Inputs  : KPRX.S3_MODEL_INPUT (from prepare_forecast_inputs.sas); only
            rows at or before each origin are read.
  Outputs : KPRX.S3_FORECASTS   rows for config A are replaced
            KPRX.S3_ESM_PARAMS  smoothing parameter estimates by origin
  Method  : PROC ESM MODEL=WINTERS (multiplicative Holt-Winters), monthly,
            LEAD=12, fitted on months 1..origin only.
============================================================================*/

%macro kprx_s3_esm;
  %local i o;
  proc datasets lib=work nolist nowarn; delete _s3e_fc _s3e_par; quit;
  %do i = 1 %to %sysfunc(countw(&kprx_s3_origins));
    %let o = %scan(&kprx_s3_origins, &i);
    proc esm data=kprx.s3_model_input(where=(origin_index = &o and month_index <= &o))
             outfor=work._s3e_f outest=work._s3e_e lead=&kprx_s3_lead back=0;
      id month interval=month;
      forecast y / model=winters;
    run;
    proc sql;
      create table work._s3e_f2 as
      select 'A' as config length=3, 'NONE' as variant length=8,
             'ESM Winters (multiplicative), history only' as model_desc length=60,
             '' as inputs length=200, 'SAS code: PROC ESM' as engine length=40,
             &o as origin_index, f.month format=yymmd7.,
             f.predict as forecast format=dollar18.2,
             f.lower as lower_95 format=dollar18.2, f.upper as upper_95 format=dollar18.2,
             '' as retained_inputs length=200
      from work._s3e_f as f
      where f.month > (select max(month) from kprx.s3_model_input
                       where origin_index = &o and month_index = &o);
    quit;
    proc append base=work._s3e_fc data=work._s3e_f2 force; run;
    data work._s3e_e2; set work._s3e_e; origin_index = &o; run;
    proc append base=work._s3e_par data=work._s3e_e2 force; run;
  %end;

  %if %sysfunc(exist(kprx.s3_forecasts)) %then %do;
    data kprx.s3_forecasts;
      set kprx.s3_forecasts(where=(config ne 'A')) work._s3e_fc;
    run;
  %end;
  %else %do;
    data kprx.s3_forecasts; set work._s3e_fc; run;
  %end;
  data kprx.s3_esm_params; set work._s3e_par; run;

  proc datasets lib=work nolist nowarn; delete _s3e_:; quit;
  %put NOTE: KPRX: ESM baseline (config A) finished for origins &kprx_s3_origins..;
%mend kprx_s3_esm;

%kprx_s3_esm
