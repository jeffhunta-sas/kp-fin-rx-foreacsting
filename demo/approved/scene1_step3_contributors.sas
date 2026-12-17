/*============================================================================
  Scene 1, step 3 - APPROVED LIVE CALL: GPI-14 / NDC contributors
  What runs : %kprx_run_investigation with step=ALL, month=2026-11,
              comparator=budget, category=GLP1, top_n=10. Prints the full
              chain (variance, PVM, exceptions, top NDCs, all checks).
  Code      : pinned to Git commit 156ccd071551ef2cd22ce186ae6d3612829637c6
  Send with : SAS MCP tool execute_sas_code. Review before approving.
  Note      : category=GLP1 is the category that step 1 ranked first. Use
              category=AUTO to let the program pick the largest absolute
              variance itself.
============================================================================*/
%let kprx_src = https://raw.githubusercontent.com/jeffhunta-sas/kp-fin-rx-foreacsting/156ccd071551ef2cd22ce186ae6d3612829637c6/sas;
filename kps url "&kprx_src/kp_rx_setup.sas";
%include kps;
options nonotes;
%kprx_include(run_spending_investigation.sas)
%kprx_run_investigation(month=2026-11, comparator=budget, category=GLP1, top_n=10, step=ALL)
options notes;
