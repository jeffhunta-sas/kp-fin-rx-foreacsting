/*============================================================================
  Program : run_full_build.sas
  Purpose : Rebuild and re-validate every technical asset in order.
              1. canonical synthetic data           generate_pharmacy_data.sas
              2. data acceptance tests              validate_demo_data.sas
              3. Scene 1 financial tests            validate_analysis.sas
                 approved-version check tests       validate_version_check.sas
              4. Scene 1 approved investigation     run_spending_investigation.sas
              5. Scene 2 enhancement regression     validate_scene2_enhancement.sas
              6. Scene 3 inputs, ESM, ARIMAX, tests prepare_forecast_inputs.sas,
                 reference_esm_baseline.sas, scene3_arimax_reference.sas,
                 validate_forecast_results.sas
  Usage   : %let kprx_src = https://raw.githubusercontent.com/jeffhunta-sas/
                            kp-fin-rx-forecasting/<commit>/sas;   (one line)
            filename kps url "&kprx_src/kp_rx_setup.sas";
            %include kps;
            %kprx_include(run_full_build.sas)
            Or set kprx_src to the sas folder of a Git clone on the server.
            From the Viya clone, submit run_full_build_job.sas, which does
            the setup and this include in one file. Submitting this file
            alone fails: %kprx_include and libref KPRX would not exist.
  Outputs : All KPRX tables; KPRX.BUILD_STATUS summarises each stage.
============================================================================*/

%global kprx_build_status;

%let kprx_gen_outlib = kprx;
%kprx_include(generate_pharmacy_data.sas)
%kprx_include(validate_demo_data.sas)
%kprx_include(validate_analysis.sas)
%kprx_include(validate_version_check.sas)
%kprx_run_investigation(month=2026-11, comparator=budget, category=AUTO, top_n=10)
%kprx_include(validate_scene2_enhancement.sas)
%kprx_include(prepare_forecast_inputs.sas)
%kprx_include(reference_esm_baseline.sas)
%kprx_include(scene3_arimax_reference.sas)
%kprx_include(validate_forecast_results.sas)

data kprx.build_status;
  length stage $40 status $24 run_datetime $20 code_source $200;
  run_datetime = put(datetime(), datetime20.);
  code_source = symget('kprx_src');
  stage = 'validate_demo_data';          status = "&kprx_data_status";     output;
  stage = 'validate_analysis';           status = "&kprx_validate_status"; output;
  stage = 'validate_version_check';      status = "&kprx_ver_status";      output;
  stage = 'scene1_investigation_gate';   status = "&kprx_inv_status";      output;
  stage = 'validate_scene2_enhancement'; status = "&kprx_s2_status";       output;
  stage = 'validate_forecast_results';   status = "&kprx_fc_status";       output;
run;

proc sql noprint;
  select ifc(sum(status ne 'PASS') = 0, 'PASS', 'FAIL') into :kprx_build_status trimmed
  from kprx.build_status;
quit;
title "run_full_build.sas: overall &kprx_build_status";
proc print data=kprx.build_status noobs; var stage status run_datetime; run;
title;
