/*============================================================================
  Scene 1, step 1 - APPROVED LIVE CALL: total and category variance
  What runs : the approved coordinator %kprx_run_investigation with
              step=VARIANCE, month=2026-11, comparator=budget
  Code      : pinned to Git commit 156ccd071551ef2cd22ce186ae6d3612829637c6
              (cannot change without changing this file)
  Data      : KPRX library in the presenter's SAS home folder (synthetic)
  Send with : SAS MCP tool execute_sas_code (Claude Code server name in
              this build: jehunt-06). Review this text before approving.
============================================================================*/
%let kprx_src = https://raw.githubusercontent.com/jeffhunta-sas/kp-fin-rx-foreacsting/156ccd071551ef2cd22ce186ae6d3612829637c6/sas;
filename kps url "&kprx_src/kp_rx_setup.sas";
%include kps;
options nonotes;
%kprx_include(run_spending_investigation.sas)
options notes;
%kprx_run_investigation(month=2026-11, comparator=budget, step=VARIANCE)
