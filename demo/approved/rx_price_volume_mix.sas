/* Pharmacy budget variance: price, volume and mix by drug category
   Runs the approved spending investigation saved in the Viya project folder.
   It first confirms the programs match the approved, tested version;
   if they do not, it stops without running. Data is synthetic. */
%let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-forecasting/sas;
%include "&kprx_src/kp_rx_setup.sas";
options nonotes;
%kprx_include(run_spending_investigation.sas)
options notes;
%kprx_run_investigation(month=2026-11, comparator=budget, step=PVM)
