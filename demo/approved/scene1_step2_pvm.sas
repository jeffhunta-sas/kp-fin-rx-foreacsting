/*============================================================================
  Scene 1, step 2 - APPROVED LIVE CALL: price-volume-mix by category
  What runs : %kprx_run_investigation with step=PVM, month=2026-11,
              comparator=budget (fixed order: volume, then mix, then price)
  Code      : pinned to Git commit 156ccd071551ef2cd22ce186ae6d3612829637c6
  Send with : SAS MCP tool execute_sas_code. Review before approving.
============================================================================*/
%let kprx_src = https://raw.githubusercontent.com/jeffhunta-sas/kp-fin-rx-foreacsting/156ccd071551ef2cd22ce186ae6d3612829637c6/sas;
filename kps url "&kprx_src/kp_rx_setup.sas";
%include kps;
options nonotes;
%kprx_include(run_spending_investigation.sas)
options notes;
%kprx_run_investigation(month=2026-11, comparator=budget, step=PVM)
