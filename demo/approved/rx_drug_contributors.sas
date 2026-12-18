/* Pharmacy budget variance: top GPI-14 and NDC drug contributors in GLP-1
   Runs the approved spending investigation saved in the Viya project folder.
   It first confirms the programs match the approved, tested version;
   if they do not, it stops without running. */
%let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-forecasting/sas;
%include "&kprx_src/kp_rx_setup.sas";
options nonotes;
%kprx_include(run_spending_investigation.sas)
%kprx_run_investigation(month=2026-11, comparator=budget, category=GLP1, top_n=10, step=ALL)
options notes;
/* Show the GPI-14 roll-up the approved program built, only if every check passed */
%if &kprx_inv_status = PASS %then %do;
  title1 "GLP-1 difference by drug (GPI-14), rolled up from NDC products";
  title2 "Overall validation gate: &kprx_inv_status   |   Approved code version: &kprx_approved_label (&kprx_approved_status)";
  proc print data=kprx.contrib_gpi14 noobs label;
    where in_top_n = 1;
    var rank_delta gpi14 first_drug_label n_ndc delta volume_effect mix_effect price_effect;
    label rank_delta = 'Rank' first_drug_label = 'Drug (first product name)' n_ndc = 'NDC products'
          delta = 'Actual minus budget' volume_effect = 'Volume' mix_effect = 'Mix' price_effect = 'Price';
  run;
  title;
%end;
