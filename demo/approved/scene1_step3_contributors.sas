/* Scene 1 - step 3: GPI-14 and NDC contributors in GLP-1
   Runs the approved spending investigation saved in the Viya project folder.
   It first confirms the programs match the approved, tested version;
   if they do not, it stops without running. Data is synthetic. */
%let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-foreacsting/sas;
%include "&kprx_src/kp_rx_setup.sas";
options nonotes;
%kprx_include(run_spending_investigation.sas)
%kprx_run_investigation(month=2026-11, comparator=budget, category=GLP1, top_n=10, step=ALL)
options notes;
