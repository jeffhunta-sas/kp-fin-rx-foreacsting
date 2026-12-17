/*============================================================================
  Program : export_results.sas
  Purpose : Write the key demo result tables to CSV in &kprx_resultdir on
            the SAS server (known-good fallback outputs) and echo each CSV
            to the listing so it can be saved to demo/results in Git.
  Inputs  : KPRX result tables produced by run_full_build.sas
  Outputs : &kprx_resultdir/<table>.csv
  Notes   : Only aggregated synthetic results; no member-level data exists
            in this demo.
============================================================================*/

options linesize=256 nocenter;

%macro _kx_export(tbl, keep=, where=);
  %local ds;
  %let ds = kprx.&tbl;
  data work._kx;
    set &ds
      %if %length(&keep) > 0 %then (keep=&keep);
      ;
    %if %length(&where) > 0 %then where &where;;
    format _numeric_ best16.;     /* raw values, no dollar or comma formatting */
  run;
  proc export data=work._kx outfile="&kprx_resultdir/&tbl..csv" dbms=csv replace; run;
  title "FILE: &tbl..csv";
  /* Echo: every CSV line is written as 200-character chunks; the first
     chunk starts with '>' and continuation chunks with '+', so a parser
     can rebuild lines longer than the listing line size exactly. */
  data _null_;
    length line $32767;
    infile "&kprx_resultdir/&tbl..csv" lrecl=32767 length=len;
    input line $varying32767. len;
    file print notitles;
    length chunk $200;
    if _n_ = 1 then put "===== BEGIN &tbl..csv =====";
    do pos = 1 to max(len, 1) by 200;
      clen = min(200, len - pos + 1);
      if clen < 1 then do; chunk = ''; clen = 0; end;
      else chunk = substr(line, pos, clen);
      if pos = 1 then put '>' chunk $varying200. clen;
      else put '+' chunk $varying200. clen;
    end;
  run;
  title;
%mend _kx_export;

%_kx_export(var_total, keep=month_key comparator comparator_spend actual_spend dollar_variance pct_variance)
%_kx_export(var_category, keep=rank_abs category_code category comparator_spend actual_spend dollar_variance pct_variance direction)
%_kx_export(pvm_total)
%_kx_export(pvm_category, keep=category_code pvm_status pvm_reason comparator_spend actual_spend delta q0_total q1_total avg_price_comparator avg_price_actual volume_effect mix_effect price_effect recon_diff)
%_kx_export(pvm_drug, keep=category_code gpi14 ndc drug_label q0 q1 spend0 spend1 p0 p0_source p1 p1_source reason_code delta volume_effect mix_effect price_effect)
%_kx_export(pvm_exceptions, keep=month_key comparator category_code gpi14 ndc drug_label q0 q1 p0_observed p1_observed assigned_price_side assigned_price_value exception_reason decomposition_status affected_spend contributed_delta volume_effect mix_effect price_effect)
%_kx_export(pvm_exc_summary)
%_kx_export(contrib_ndc, keep=rank_delta tie_with_previous ndc gpi14 drug_label delta volume_effect mix_effect price_effect rank_volume rank_mix rank_price)
%_kx_export(inv_checks, keep=routine check_name abs_difference tolerance result)
%_kx_export(validation_data, keep=test_id expected observed result)
%_kx_export(validation_analysis, keep=test_group test_id expected observed abs_diff result)
%_kx_export(validation_scene2, keep=test_id expected observed result)
%_kx_export(validation_forecast, keep=test_id expected observed result)
%_kx_export(recon_scene1_scene3, keep=month_key scene3_target drug_sum cat_sum n_drug_rows abs_difference result)
%_kx_export(s3_comparison)
%_kx_export(s3_metrics, keep=config variant origin_index n_months mape mae bias bias_pct retained_inputs)
%_kx_export(s3_model_log, keep=config variant origin_index status n_log_warnings selected_model retained_inputs n_train_months)
%_kx_export(s3_predictor_profile)
%_kx_export(build_status, keep=stage status run_datetime code_source)

proc datasets lib=work nolist nowarn; delete _kx; quit;
options linesize=132 center;
