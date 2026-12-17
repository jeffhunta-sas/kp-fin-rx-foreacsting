/*============================================================================
  Program : prepare_forecast_inputs.sas
  Purpose : Scene 3 forecasting inputs with an origin-by-origin
            information cutoff (no look-ahead):
              - for each forecast origin, project every candidate
                predictor 12 months ahead using ONLY data through that
                origin (pre-specified method: Holt linear-trend ESM)
              - build one model-input table per origin: actual spend and
                observed predictors through the origin; missing spend and
                PROJECTED predictors after it
              - profile predictors (variability, correlations) on the
                primary training window
              - load the primary-origin table to CASUSER for SAS Visual
                Forecasting
  Inputs  : KPRX.RX_MONTHLY_HISTORY
  Outputs : KPRX.S3_PREDICTOR_PROJECTIONS  origin x month x variable
            KPRX.S3_MODEL_INPUT            origin x month (model input)
            KPRX.S3_VF_INPUT_O48           primary origin table for VF
            KPRX.S3_PREDICTOR_PROFILE      variability and correlations
            CASUSER.KPRX_S3_VF_INPUT_O48 (+ .sashdat saved in CASUSER)
  Design  : Origins (month index): 36 40 44 48  (Nov 2024, Mar 2025,
            Jul 2025, Nov 2025). Primary origin 48: train Dec 2021 - Nov
            2025 (48 months), untouched holdout Dec 2025 - Nov 2026 (12).
            Horizon 12 months for every origin.
            Candidate predictors (reference categories omitted):
              members; LOB shares Medicare, Medicaid, Exchange (ref:
              Commercial); age shares 0-17, 45-64, 65+ (ref: 18-44);
              female share (ref: male).
            Projection method chosen before any model was run and not
            tuned afterwards. The holdout actual spend is NOT stored in
            the model-input tables.
============================================================================*/

%global kprx_s3_origins kprx_s3_primary kprx_s3_lead kprx_s3_predictors
        kprx_s3_proj_method kprx_s3_version kprx_s3_load_cas;
%let kprx_s3_origins     = 36 40 44 48;
%let kprx_s3_primary     = 48;
%let kprx_s3_lead        = 12;
%let kprx_s3_predictors  = members share_lob_medicare share_lob_medicaid share_lob_exchange
                           share_age_0_17 share_age_45_64 share_age_65p share_female;
%let kprx_s3_proj_method = LINEAR;
%let kprx_s3_version     = KPRX-S3-1.0.0;
%if %length(&kprx_s3_load_cas) = 0 %then %do; %let kprx_s3_load_cas = YES; %end;

%macro kprx_s3_prepare;
  %local i o n v;
  proc datasets lib=work nolist nowarn; delete _s3p_all; quit;

  %do i = 1 %to %sysfunc(countw(&kprx_s3_origins));
    %let o = %scan(&kprx_s3_origins, &i);
    proc esm data=kprx.rx_monthly_history(where=(month_index <= &o))
             outfor=work._s3p_f lead=&kprx_s3_lead back=0;
      id month interval=month;
      forecast &kprx_s3_predictors / model=&kprx_s3_proj_method;
    run;
    proc sql;
      create table work._s3p_o as
      select &o as origin_index,
             (select month from kprx.rx_monthly_history where month_index = &o)
               as origin_month format=yymmd7.,
             f.month format=yymmd7.,
             upcase(f._name_) as variable length=32,
             f.predict as projected_value,
             f.lower as projected_lower, f.upper as projected_upper,
             "ESM model=&kprx_s3_proj_method (Holt linear trend)" as method length=48,
             (select min(month) from kprx.rx_monthly_history) as train_start format=yymmd7.,
             calculated origin_month as train_end format=yymmd7.,
             &o as n_train_months,
             "&kprx_s3_version" as projection_version length=16,
             datetime() as created_dt format=datetime20.
      from work._s3p_f as f
      where f.month > (select month from kprx.rx_monthly_history where month_index = &o);
    quit;
    proc append base=work._s3p_all data=work._s3p_o force; run;
  %end;

  data kprx.s3_predictor_projections;
    set work._s3p_all;
    label projected_value = 'Projected predictor value (made at origin; not realized)';
  run;

  proc sort data=work._s3p_all out=work._s3p_s; by origin_index month variable; run;
  proc transpose data=work._s3p_s out=work._s3p_wide(drop=_name_) prefix=p_;
    by origin_index month;
    id variable;
    var projected_value;
  run;

  data work._s3_origins;
    do i = 1 to countw("&kprx_s3_origins");
      origin_index = input(scan("&kprx_s3_origins", i), 8.);
      output;
    end;
    keep origin_index;
  run;

  proc sql;
    create table kprx.s3_model_input as
    select o.origin_index, h.month format=yymmd7., h.month_key, h.month_index,
           case when h.month_index <= o.origin_index then h.actual_spend else . end
             as y format=dollar18.2 label='Actual spend (missing after the origin)',
           %let n = %sysfunc(countw(&kprx_s3_predictors));
           %do i = 1 %to &n;
             %let v = %scan(&kprx_s3_predictors, &i);
             case when h.month_index <= o.origin_index then h.&v else p.p_%upcase(&v) end as &v,
           %end;
           case when h.month_index <= o.origin_index then 'OBSERVED ' else 'PROJECTED' end
             as input_source length=9,
           "&kprx_s3_version" as projection_version length=16
    from work._s3_origins as o
         inner join kprx.rx_monthly_history as h
           on h.month_index <= o.origin_index + &kprx_s3_lead
         left join work._s3p_wide as p
           on p.origin_index = o.origin_index and p.month = h.month
    order by o.origin_index, h.month;
  quit;

  data kprx.s3_vf_input_o&kprx_s3_primary;
    set kprx.s3_model_input(where=(origin_index = &kprx_s3_primary));
    drop origin_index projection_version;
  run;

  /* Predictor profile on the primary training window */
  proc means data=kprx.rx_monthly_history(where=(month_index <= &kprx_s3_primary)) noprint;
    var actual_spend &kprx_s3_predictors;
    output out=work._s3_m(drop=_type_ _freq_) mean= std= min= max= / autoname;
  run;
  proc corr data=kprx.rx_monthly_history(where=(month_index <= &kprx_s3_primary))
            outp=work._s3_c(where=(_type_ = 'CORR')) noprint;
    var actual_spend &kprx_s3_predictors;
  run;
  data kprx.s3_predictor_profile;
    length variable $32;
    set work._s3_c(rename=(_name_ = variable));
    variable = upcase(variable);
    drop _type_;
  run;
  data kprx.s3_predictor_summary;
    set work._s3_m;
  run;

  %if &kprx_s3_load_cas = YES %then %do;
    cas kprx_s3_sess;
    proc casutil;
      load data=kprx.s3_vf_input_o&kprx_s3_primary outcaslib="casuser"
           casout="KPRX_S3_VF_INPUT_O&kprx_s3_primary" replace;
      save casdata="KPRX_S3_VF_INPUT_O&kprx_s3_primary" incaslib="casuser"
           outcaslib="casuser" casout="KPRX_S3_VF_INPUT_O&kprx_s3_primary..sashdat" replace;
    quit;
    cas kprx_s3_sess terminate;
  %end;

  proc datasets lib=work nolist nowarn; delete _s3p_: _s3_:; quit;
  %put NOTE: KPRX: Scene 3 inputs prepared for origins &kprx_s3_origins..;
%mend kprx_s3_prepare;

%kprx_s3_prepare
