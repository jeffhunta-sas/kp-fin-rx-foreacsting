/*============================================================================
  Program : validate_forecast_results.sas
  Purpose : Scene 3 evaluation and leakage tests.
            - no look-ahead: projections use only data to each origin;
              model inputs after the origin are projections, spend missing
            - alignment: every model has the same 12 holdout months per
              origin and was trained on the same months
            - accuracy on held-out actuals: MAPE (all actuals > 0), MAE
              in dollars, signed bias (forecast minus actual)
            - comparisons: B-H versus the no-input ARIMAX control (A2)
              first, then versus the ESM benchmark (A)
            - metrics computed two independent ways and compared
  Inputs  : KPRX.S3_FORECASTS, KPRX.S3_MODEL_INPUT,
            KPRX.S3_PREDICTOR_PROJECTIONS, KPRX.S3_MODEL_LOG,
            KPRX.RX_MONTHLY_HISTORY (holdout actuals; read only here)
  Outputs : KPRX.S3_ERRORS        per model x origin x month errors
            KPRX.S3_METRICS       per model x origin MAPE / MAE / bias
            KPRX.S3_COMPARISON    one row per model (primary origin and
                                  rolling-origin average)
            KPRX.VALIDATION_FORECAST  tests (PASS/FAIL)
            Macro variable KPRX_FC_STATUS = PASS or FAIL
============================================================================*/

%global kprx_fc_status;
%let kprx_fc_status = FAIL;

/*--- Errors and metrics (path 1: SQL) */
proc sql;
  create table kprx.s3_errors as
  select f.config, f.variant, f.origin_index, f.month format=yymmd7.,
         h.month_index - f.origin_index as horizon,
         f.forecast format=dollar18.2, h.actual_spend as actual format=dollar18.2,
         f.forecast - h.actual_spend as error format=dollar18.2,
         abs(calculated error) as abs_error format=dollar18.2,
         case when h.actual_spend > 0 then 100 * calculated abs_error / h.actual_spend else . end
           as ape format=8.4,
         f.inputs, f.retained_inputs, f.engine
  from kprx.s3_forecasts as f
       inner join kprx.rx_monthly_history as h on f.month = h.month
  order by f.config, f.variant, f.origin_index, f.month;

  create table kprx.s3_metrics as
  select config, variant, origin_index, count(*) as n_months,
         mean(ape) as mape format=8.4, mean(abs_error) as mae format=dollar18.2,
         mean(error) as bias format=dollar18.2,
         100 * sum(error) / sum(actual) as bias_pct format=8.4,
         sum(missing(ape)) as n_mape_excluded,
         max(inputs) as inputs length=200, max(retained_inputs) as retained_inputs length=200,
         max(engine) as engine length=40
  from kprx.s3_errors
  group by config, variant, origin_index;
quit;

/*--- Metrics (path 2: data step accumulation, independent of the SQL above) */
proc sort data=kprx.s3_errors out=work._vf_e; by config variant origin_index; run;
data work._vf_m2(keep=config variant origin_index mape2 mae2 bias2);
  set work._vf_e;
  by config variant origin_index;
  if first.origin_index then do; s_ape = 0; s_ae = 0; s_e = 0; n = 0; end;
  s_ape + abs(forecast - actual) / actual * 100;
  s_ae  + abs(forecast - actual);
  s_e   + (forecast - actual);
  n + 1;
  if last.origin_index then do;
    mape2 = s_ape / n; mae2 = s_ae / n; bias2 = s_e / n; output;
  end;
run;

/*--- Comparison table */
proc sql;
  create table work._vf_base as
  select origin_index, mape as a2_mape, mae as a2_mae
  from kprx.s3_metrics where config = 'A2';
  create table work._vf_esm as
  select origin_index, mape as a_mape, mae as a_mae
  from kprx.s3_metrics where config = 'A';

  create table work._vf_all as
  select m.*, b.a2_mape, b.a2_mae, e.a_mape, e.a_mae,
         m.mape - b.a2_mape as d_mape_vs_a2, m.mae - b.a2_mae as d_mae_vs_a2,
         m.mape - e.a_mape as d_mape_vs_a,   m.mae - e.a_mae as d_mae_vs_a
  from kprx.s3_metrics as m
       left join work._vf_base as b on m.origin_index = b.origin_index
       left join work._vf_esm  as e on m.origin_index = e.origin_index;

  create table kprx.s3_comparison as
  select p.config, p.variant, p.inputs,
         p.retained_inputs as retained_inputs_primary length=200,
         p.mape as mape_primary format=8.3, p.mae as mae_primary format=dollar14.0,
         p.bias as bias_primary format=dollar14.0, p.bias_pct as bias_pct_primary format=8.3,
         p.d_mape_vs_a2 as d_mape_vs_a2_primary format=8.3,
         p.d_mape_vs_a  as d_mape_vs_a_primary format=8.3,
         r.mape_roll format=8.3, r.mae_roll format=dollar14.0, r.bias_roll format=dollar14.0,
         r.d_mape_vs_a2_roll format=8.3, r.d_mape_vs_a_roll format=8.3,
         r.n_origins, r.n_origins_better_than_a2, r.n_origins_better_than_a,
         coalesce(w.n_runs_with_warnings, 0) as n_runs_with_warnings,
         'Comparable: same origins, 12-month horizon, holdout actuals and origin-time input projections'
           as comparability length=100
  from work._vf_all(where=(origin_index = &kprx_s3_primary)) as p
       inner join
       (select config, variant, mean(mape) as mape_roll, mean(mae) as mae_roll, mean(bias) as bias_roll,
               mean(d_mape_vs_a2) as d_mape_vs_a2_roll, mean(d_mape_vs_a) as d_mape_vs_a_roll,
               count(*) as n_origins, sum(mape < a2_mape) as n_origins_better_than_a2,
               sum(mape < a_mape) as n_origins_better_than_a
        from work._vf_all group by config, variant) as r
       on p.config = r.config and p.variant = r.variant
       left join
       (select config, variant, sum(status = 'WARNING') as n_runs_with_warnings
        from kprx.s3_model_log group by config, variant) as w
       on p.config = w.config and p.variant = w.variant
  order by case p.config when 'A' then 0 when 'A2' then 1 else 2 end, p.config, p.variant;
quit;

/*--- Tests */
proc sql noprint;
  select count(*) into :vf_n_orig trimmed
  from (select distinct origin_index from kprx.s3_model_input);
quit;

proc sql;
  create table work._vf_t as
  select 'projections_use_only_origin_data' as test_id length=48,
         'Every projection: train_end = origin month, n_train = origin, month after origin'
           as description length=96,
         '0' as expected length=40,
         put(sum(p.train_end ne h.month or p.n_train_months ne p.origin_index or p.month <= p.train_end), best12. -l)
           as observed length=40
  from kprx.s3_predictor_projections as p
       inner join kprx.rx_monthly_history as h on h.month_index = p.origin_index
  union all
  select 'model_input_future_rows_are_projections',
         'After each origin: spend missing, inputs flagged PROJECTED and equal to stored projection',
         '0',
         put(sum(not missing(i.y) or i.input_source ne 'PROJECTED' or abs(i.members - p.projected_value) > 1e-9), best12. -l)
  from kprx.s3_model_input as i
       inner join kprx.s3_predictor_projections as p
         on p.origin_index = i.origin_index and p.month = i.month and p.variable = 'MEMBERS'
  where i.month_index > i.origin_index
  union all
  select 'model_input_history_rows_match_source',
         'At or before each origin: spend and inputs equal the canonical history',
         '0',
         put(sum(abs(i.y - h.actual_spend) > 1e-9 or abs(i.members - h.members) > 1e-9
                 or abs(i.share_female - h.share_female) > 1e-12 or i.input_source ne 'OBSERVED'), best12. -l)
  from kprx.s3_model_input as i inner join kprx.rx_monthly_history as h on i.month = h.month
  where i.month_index <= i.origin_index
  union all
  select 'all_model_origin_runs_present',
         'Each origin has A, A2 and B-H FORCED and SELECT forecasts (16 per origin)',
         cats(16 * &vf_n_orig), put(count(*), best12. -l)
  from (select distinct config, variant, origin_index from kprx.s3_forecasts)
  union all
  select 'every_run_has_12_aligned_months',
         'Each model x origin has exactly the 12 months after its origin',
         '0', put(sum(n ne 12 or minh ne 1 or maxh ne 12), best12. -l)
  from (select config, variant, origin_index, count(*) as n, min(horizon) as minh, max(horizon) as maxh
        from kprx.s3_errors group by config, variant, origin_index)
  union all
  select 'all_arimax_runs_produced_forecasts',
         'Every ARIMAX run identified a model and forecast (status OK or WARNING, not FAILED)',
         '0', put(sum(status not in ('OK', 'WARNING')), best12. -l)
  from kprx.s3_model_log
  union all
  select 'arimax_trained_on_origin_months_only',
         'Every ARIMAX identification used exactly the months up to its origin',
         '0', put(sum(n_train_months ne origin_index), best12. -l)
  from kprx.s3_model_log
  union all
  select 'mape_valid_actuals_positive',
         'No holdout month excluded from MAPE (all actuals > 0)',
         '0', put(sum(n_mape_excluded), best12. -l)
  from kprx.s3_metrics
  union all
  select 'metrics_two_paths_agree',
         'MAPE, MAE and bias from SQL equal the independent data-step calculation',
         '<= 1e-6',
         put(max(abs(m.mape - d.mape2) + abs(m.mae - d.mae2) + abs(m.bias - d.bias2)), best12. -l)
  from kprx.s3_metrics as m inner join work._vf_m2 as d
       on m.config = d.config and m.variant = d.variant and m.origin_index = d.origin_index;
quit;

data kprx.validation_forecast;
  length run_datetime $20 result $4 code_source $200;
  set work._vf_t;
  if test_id = 'metrics_two_paths_agree' then result = ifc(input(observed, best12.) <= 1e-6, 'PASS', 'FAIL');
  else result = ifc(strip(expected) = strip(observed), 'PASS', 'FAIL');
  run_datetime = put(datetime(), datetime20.);
  code_source = symget('kprx_src');
run;

proc sql noprint;
  select ifc(sum(result ne 'PASS') = 0, 'PASS', 'FAIL') into :kprx_fc_status trimmed
  from kprx.validation_forecast;
quit;

title1 "validate_forecast_results.sas: overall &kprx_fc_status";
proc print data=kprx.validation_forecast noobs; var test_id expected observed result; run;
title2 "Model comparison: primary origin (train to Nov 2025, holdout Dec 2025 - Nov 2026) and rolling-origin average";
title3 'd_mape_vs_a2 < 0 means the inputs improved on the no-input ARIMAX control';
proc print data=kprx.s3_comparison noobs;
  var config variant mape_primary mae_primary bias_primary d_mape_vs_a2_primary d_mape_vs_a_primary
      mape_roll d_mape_vs_a2_roll n_origins_better_than_a2 retained_inputs_primary;
run;
title;

proc datasets lib=work nolist nowarn; delete _vf_:; quit;
%put NOTE: KPRX: validate_forecast_results finished. Status=&kprx_fc_status;
