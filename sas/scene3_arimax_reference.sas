/*============================================================================
  Program : scene3_arimax_reference.sas
  Purpose : Code-based reference run of the Scene 3 ARIMAX configurations
            A2-H with SAS High-Performance Forecasting procedures
            (PROC HPFDIAGNOSE to identify, PROC HPFENGINE to forecast).
            It gives a reproducible, inspectable result set to compare
            with the Visual Forecasting project. It is NOT the Visual
            Forecasting project and must not be presented as one.
  Inputs  : KPRX.S3_MODEL_INPUT (observed history to each origin; projected
            predictors after it; spend missing after it)
  Outputs : KPRX.S3_FORECASTS       rows for configs A2-H replaced
            KPRX.S3_MODEL_LOG       one row per config x variant x origin:
                                    status, selected model, retained inputs
            KPRX.S3_ARIMAX_PARAMS   parameter estimates (evidence of which
                                    inputs each model actually kept)
  Configs : A2 none | B members | C LOB shares | D age shares |
            E female share | F = B + C | G = D + E | H = all candidates
  Variants: FORCED  every listed input REQUIRED=YES (controlled comparison)
            SELECT  every listed input REQUIRED=MAYBE (automatic selection;
                    a selection result is not evidence of incremental
                    accuracy or causation)
            NONE    A2 only
  Method  : HPFDIAGNOSE ARIMAX family only (no ESM, no UCM), selection
            criterion MAPE on the training months, default settings
            otherwise. Identification uses months 1..origin only. Future
            input values are the origin-time projections (CONTROLLABLE).
============================================================================*/

data work._s3a_cfg;
  infile datalines dlm='|' truncover;
  length config $3 inputs $200;
  input config $ inputs $;
datalines;
A2|
B|members
C|share_lob_medicare share_lob_medicaid share_lob_exchange
D|share_age_0_17 share_age_45_64 share_age_65p
E|share_female
F|members share_lob_medicare share_lob_medicaid share_lob_exchange
G|share_age_0_17 share_age_45_64 share_age_65p share_female
H|members share_lob_medicare share_lob_medicaid share_lob_exchange share_age_0_17 share_age_45_64 share_age_65p share_female
;
run;

%macro _s3a_one(config, variant, inputs, o);
  %local req j rc_d rc_e rc_cc sel retained n_train;
  %global _s3a_nwarn;
  %if &variant = FORCED %then %let req = YES;
  %else %let req = MAYBE;

  proc datasets lib=work nolist nowarn memtype=(data catalog);
    delete _s3a_dg _s3a_f _s3a_pe _s3a_mr;
  quit;

  /* Capture this run's log so any WARNING can be attributed to it */
  filename _s3alog temp;
  proc printto log=_s3alog new; run;
  proc hpfdiagnose data=kprx.s3_model_input(where=(origin_index = &o and month_index <= &o))
                   outest=work._s3a_dg modelrepository=work._s3a_mr criterion=mape;
    id month interval=month;
    forecast y;
    %if %length(&inputs) > 0 %then %do;
      %do j = 1 %to %sysfunc(countw(&inputs, %str( )));
        input %scan(&inputs, &j, %str( )) / required=&req;
      %end;
    %end;
    arimax;
  run;
  %let rc_d = &syserr;

  proc hpfengine data=kprx.s3_model_input(where=(origin_index = &o))
                 inest=work._s3a_dg modelrepository=work._s3a_mr
                 outfor=work._s3a_f outest=work._s3a_pe lead=&kprx_s3_lead;
    id month interval=month;
    forecast y;
    %if %length(&inputs) > 0 %then %do; controllable &inputs; %end;
  run;
  %let rc_e = &syserr;
  proc printto; run;
  %let _s3a_nwarn = 0;
  data _null_;
    infile _s3alog end=eof;
    input;
    if index(_infile_, 'WARNING:') = 1 or index(_infile_, 'ERROR:') = 1 then do;
      n + 1;
      putlog _infile_ " [config=&config variant=&variant origin=&o]";
    end;
    if eof then call symputx('_s3a_nwarn', n);
  run;
  filename _s3alog clear;
  %let rc_cc = &_s3a_nwarn;   /* number of WARNING/ERROR lines in this run's log */

  %let sel = ;
  %let retained = ;
  %if %sysfunc(exist(work._s3a_pe)) %then %do;
    proc sql noprint;
      select max(_model_) into :sel trimmed from work._s3a_pe;
      select distinct lowcase(_dsvar_) into :retained separated by ' '
        from work._s3a_pe where upcase(_vartype_) = 'INPUT';
    quit;
    data work._s3a_pe2;
      length config $3 variant $8;
      set work._s3a_pe;
      config = "&config"; variant = "&variant"; origin_index = &o;
    run;
    proc append base=work._s3a_params data=work._s3a_pe2 force; run;
  %end;

  proc sql noprint;
    select count(*) into :n_train trimmed from kprx.s3_model_input
    where origin_index = &o and month_index <= &o and not missing(y);
  quit;

  %if %sysfunc(exist(work._s3a_f)) %then %do;
    proc sql;
      create table work._s3a_f2 as
      select "&config" as config length=3, "&variant" as variant length=8,
             "ARIMAX (HPFDIAGNOSE auto-identified)" as model_desc length=60,
             "&inputs" as inputs length=200, 'SAS code: PROC HPFDIAGNOSE/HPFENGINE' as engine length=40,
             &o as origin_index, f.month format=yymmd7.,
             f.predict as forecast format=dollar18.2,
             f.lower as lower_95 format=dollar18.2, f.upper as upper_95 format=dollar18.2,
             "&retained" as retained_inputs length=200
      from work._s3a_f as f
      where f.month > (select max(month) from kprx.s3_model_input
                       where origin_index = &o and month_index = &o);
    quit;
    proc append base=work._s3a_fc data=work._s3a_f2 force; run;
  %end;

  data work._s3a_l;
    length config $3 variant $8 inputs retained_inputs $200 selected_model $32 status $8;
    config = "&config"; variant = "&variant"; origin_index = &o; inputs = "&inputs";
    syserr_diagnose = &rc_d; syserr_engine = &rc_e; n_log_warnings = &rc_cc;
    selected_model = "&sel"; retained_inputs = "&retained"; n_train_months = &n_train;
    if &rc_d <= 4 and &rc_e <= 4 and "&sel" ne '' then status = ifc(&rc_cc = 0, 'OK', 'WARNING');
    else status = 'FAILED';
    label status = 'OK; WARNING = forecast produced but SAS issued a warning (see log); FAILED';
  run;
  proc append base=work._s3a_log data=work._s3a_l force; run;
%mend _s3a_one;

%macro kprx_s3_arimax;
  %local k n i o cfg inp;
  proc datasets lib=work nolist nowarn; delete _s3a_fc _s3a_log _s3a_params; quit;
  proc sql noprint;
    select count(*) into :n trimmed from work._s3a_cfg;
  quit;
  %do k = 1 %to &n;
    data _null_;
      set work._s3a_cfg(firstobs=&k obs=&k);
      call symputx('cfg', config, 'L');
      call symputx('inp', inputs, 'L');
    run;
    %do i = 1 %to %sysfunc(countw(&kprx_s3_origins));
      %let o = %scan(&kprx_s3_origins, &i);
      %if %length(&inp) = 0 %then %do;
        %_s3a_one(&cfg, NONE, , &o)
      %end;
      %else %do;
        %_s3a_one(&cfg, FORCED, &inp, &o)
        %_s3a_one(&cfg, SELECT, &inp, &o)
      %end;
    %end;
  %end;

  %if %sysfunc(exist(kprx.s3_forecasts)) %then %do;
    data kprx.s3_forecasts;
      set kprx.s3_forecasts(where=(config = 'A')) work._s3a_fc;
    run;
  %end;
  %else %do;
    data kprx.s3_forecasts; set work._s3a_fc; run;
  %end;
  data kprx.s3_model_log; set work._s3a_log; run;
  data kprx.s3_arimax_params; set work._s3a_params; run;

  proc datasets lib=work nolist nowarn memtype=(data catalog); delete _s3a_:; quit;
  %put NOTE: KPRX: ARIMAX reference configurations finished.;
%mend kprx_s3_arimax;

%kprx_s3_arimax
