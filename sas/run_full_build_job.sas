/*============================================================================
  Program : run_full_build_job.sas
  Purpose : One-file entry point for a full rebuild of the KP Rx synthetic
            demo. Submit THIS file (in SAS Studio or as a background job),
            not run_full_build.sas: run_full_build.sas needs
            kp_rx_setup.sas to run first in the same session, because the
            setup file assigns the KPRX library and defines %kprx_include.
  Inputs  : Demo programs in the team Git clone on the Viya server
            (&kprx_src below), branch claude/kp-rx-build or later.
  Outputs : KPRX tables in <your home>/kp_rx_demo/data, including
            KPRX.BUILD_STATUS, and the Scene 3 input table
            CASUSER.KPRX_S3_VF_INPUT_O48 in your personal caslib.
            Last log line: KPRX FULLBUILD: overall=PASS SYSCC=0 when
            everything passed.
  Notes   : Expected in a passing log: 5 ERROR lines from deliberate
            failure tests (approved-version and gate tests) and 4 WARNING
            lines from 2 ARIMAX runs ("estimates may not have
            converged"). Judge the run by the overall status line, not by
            the presence of ERROR lines.
            All data is synthetic. No credentials are read or stored.
============================================================================*/

%let kprx_src = /mnt/viya-share/data/us_state_and_local/@repos/kp-fin-rx-forecasting/sas;

%include "&kprx_src/kp_rx_setup.sas";
%kprx_include(run_full_build.sas)

%put NOTE: KPRX FULLBUILD: overall=&kprx_build_status SYSCC=&syscc;
