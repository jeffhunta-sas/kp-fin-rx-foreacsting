/*============================================================================
  Program : validate_version_check.sas
  Purpose : Test the approved-version check used by the Scene 1 coordinator.
            Copies the five Scene 1 programs and the approved list from
            &kprx_src into a temporary folder in the SAS WORK area, then:
              1. unchanged copy                      -> CONFIRMED, and the
                                                        investigation runs with gate PASS
              2. Windows line endings + indentation  -> still CONFIRMED
              3. one real code change                -> NOT_CONFIRMED and the
                                                        investigation refuses to run
              4. approved list missing               -> NOT_CONFIRMED
            Finally re-checks the original location (must be CONFIRMED).
  Inputs  : &kprx_src (folder or pinned GitHub raw URL); KPRX data tables
  Outputs : KPRX.VALIDATION_VERSION  one row per test (PASS/FAIL)
            Macro variable KPRX_VER_STATUS = PASS or FAIL
  Notes   : Only temporary copies in WORK are modified; the originals are
            never changed.
============================================================================*/

%global kprx_ver_status vc_src_orig vc_tmp vc_s1 vc_s2 vc_s3 vc_s4 vc_gate1 vc_gate3 vc_ran3;
%let kprx_ver_status = FAIL;
%let vc_src_orig = &kprx_src;
%let vc_tmp = %sysfunc(pathname(work))/kpvc;

/* Temporary project folder: kpvc/sas and kpvc/demo/approved */
data _null_;
  w = pathname('work');
  rc = dcreate('kpvc', w);
  rc = dcreate('sas', cats(w, '/kpvc'));
  rc = dcreate('demo', cats(w, '/kpvc'));
  rc = dcreate('approved', cats(w, '/kpvc/demo'));
run;

%macro _vc_copy(relpath, crlf=NO, edit=NO);
  %local is_url srcroot;
  %let is_url = %eval(%index(%lowcase(&vc_src_orig), https://) = 1);
  %let srcroot = %substr(&vc_src_orig, 1, %eval(%length(&vc_src_orig) - 4));
  %if &is_url %then %do; filename _vcs url "&srcroot/&relpath"; %end;
  %else %do; filename _vcs "&srcroot/&relpath"; %end;
  filename _vcd "&vc_tmp/&relpath";
  data _null_;
    length line $32767;
    infile _vcs lrecl=32767 length=len end=eof;
    input line $varying32767. len;
    file _vcd lrecl=32767;
    %if &crlf = YES %then %do;
      /* simulate a Windows-edited copy: indent every line, add CR at the end */
      put '  ' line $varying32767. len '0D'x;
    %end;
    %else %do;
      put line $varying32767. len;
    %end;
    %if &edit = YES %then %do;
      if eof then put '%put NOTE: an unapproved change;';
    %end;
  run;
  filename _vcs clear; filename _vcd clear;
%mend _vc_copy;

%macro _vc_copy_all(crlf=NO, edit_file=, manifest=YES);
  %local i f;
  %do i = 1 %to 5;
    %let f = %scan(kp_rx_setup.sas run_spending_investigation.sas calculate_variances.sas
                   analyze_spending_drivers.sas identify_drug_contributors.sas, &i, %str( ));
    %if &f = &edit_file %then %do; %_vc_copy(sas/&f, crlf=&crlf, edit=YES) %end;
    %else %do; %_vc_copy(sas/&f, crlf=&crlf) %end;
  %end;
  %if &manifest = YES %then %do;
    %_vc_copy(demo/approved/approved_versions.txt)
  %end;
  %else %do;
    data _null_; rc = filename('_vcm', "&vc_tmp/demo/approved/approved_versions.txt"); rc = fdelete('_vcm'); run;
  %end;
%mend _vc_copy_all;

/* 1. unchanged copy, loaded from a folder (as from the Viya Git clone) and run */
%_vc_copy_all()
%let kprx_src = &vc_tmp/sas;
%kprx_include(run_spending_investigation.sas)
%let vc_s1 = &kprx_approved_status;
ods exclude all;
%kprx_run_investigation(month=2026-11, comparator=budget, step=ALL, inlib=kprx, outlib=work)
ods exclude none;
%let vc_gate1 = &kprx_inv_status;

/* 2. line endings and indentation only */
%_vc_copy_all(crlf=YES)
%kprx_verify_approved()
%let vc_s2 = &kprx_approved_status;

/* 3. a real change in one routine; load the coordinator from that copy and try to run */
%_vc_copy_all(edit_file=analyze_spending_drivers.sas)
proc datasets lib=work nolist nowarn; delete var_total; quit;
%kprx_include(run_spending_investigation.sas)
%let vc_s3 = &kprx_approved_status;
ods exclude all;
%kprx_run_investigation(month=2026-11, comparator=budget, step=VARIANCE, inlib=kprx, outlib=work)
ods exclude none;
%let vc_gate3 = &kprx_inv_status;
%let vc_ran3 = %sysfunc(exist(work.var_total));

/* 4. approved list missing */
%_vc_copy_all(manifest=NO)
%kprx_verify_approved()
%let vc_s4 = &kprx_approved_status;

/* Restore: original location, reload the approved programs */
%let kprx_src = &vc_src_orig;
%kprx_include(run_spending_investigation.sas)

data kprx.validation_version;
  length test_id $40 description $90 expected observed $40 result $4 run_datetime $20 code_source $200;
  run_datetime = put(datetime(), datetime20.); code_source = symget('kprx_src');
  test_id = 'unchanged_copy_confirmed'; description = 'Exact copy of the approved programs';
  expected = 'CONFIRMED'; observed = "&vc_s1"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  test_id = 'folder_copy_runs_and_passes'; description = 'Coordinator loaded from the folder copy runs step=ALL with gate PASS';
  expected = 'PASS'; observed = "&vc_gate1"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  test_id = 'line_endings_indent_confirmed'; description = 'Same code with CRLF line endings and extra indentation';
  expected = 'CONFIRMED'; observed = "&vc_s2"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  test_id = 'code_change_rejected'; description = 'One added statement in analyze_spending_drivers.sas';
  expected = 'NOT_CONFIRMED'; observed = "&vc_s3"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  test_id = 'code_change_blocks_investigation'; description = 'Coordinator refuses to run: gate FAIL and no output tables';
  expected = 'FAIL 0'; observed = "&vc_gate3 &vc_ran3"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  test_id = 'missing_list_rejected'; description = 'approved_versions.txt absent';
  expected = 'NOT_CONFIRMED'; observed = "&vc_s4"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  test_id = 'original_location_confirmed'; description = 'Programs at the original kprx_src after the tests';
  expected = 'CONFIRMED'; observed = "&kprx_approved_status"; result = ifc(expected = observed, 'PASS', 'FAIL'); output;
run;

proc sql noprint;
  select ifc(sum(result ne 'PASS') = 0, 'PASS', 'FAIL') into :kprx_ver_status trimmed
  from kprx.validation_version;
quit;
title1 "validate_version_check.sas: overall &kprx_ver_status";
proc print data=kprx.validation_version noobs; var test_id expected observed result; run;
title;
%put NOTE: KPRX: validate_version_check finished. Status=&kprx_ver_status;
