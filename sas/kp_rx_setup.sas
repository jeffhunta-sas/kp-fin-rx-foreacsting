/*============================================================================
  Program : kp_rx_setup.sas
  Purpose : Shared settings for the KP pharmacy finance synthetic demo.
            Assigns the KPRX library, creates the storage folders, and
            defines %kprx_include, which loads the other demo programs
            either from a folder on the SAS server or from a pinned
            GitHub commit URL.
  Inputs  : Optional macro variables set BEFORE this file is included:
              kprx_root  - folder for demo tables and results
                           (default: <your home>/kp_rx_demo)
              kprx_src   - where the demo .sas files live: a folder path
                           or a URL prefix such as
                           https://raw.githubusercontent.com/<owner>/<repo>/<commit>
  Outputs : Libref KPRX (data), fileref-free helper macro %kprx_include,
            global macro variables kprx_root, kprx_src, kprx_datadir,
            kprx_resultdir.
  Notes   : All data in this demo is synthetic. No credentials are read
            or stored by any program in this repository.
============================================================================*/

%global kprx_root kprx_src kprx_datadir kprx_resultdir kprx_inc_n kprx_gen_outlib;

%if %length(&kprx_root) = 0 %then %do; %let kprx_root = %sysget(HOME)/kp_rx_demo; %end;
%let kprx_datadir   = &kprx_root/data;
%let kprx_resultdir = &kprx_root/results;
%if %length(&kprx_inc_n) = 0 %then %do; %let kprx_inc_n = 0; %end;

/* Create the storage folders if they do not exist yet */
data _null_;
  length root sub $512;
  root = symget('kprx_root');
  if fileexist(root) = 0 then do;
    parent = substr(root, 1, length(root) - length(scan(root, -1, '/')) - 1);
    rc = dcreate(scan(root, -1, '/'), parent);
  end;
  do sub = 'data', 'results';
    if fileexist(catx('/', root, sub)) = 0 then rc = dcreate(strip(sub), root);
  end;
run;

libname kprx "&kprx_datadir";

/*----------------------------------------------------------------------------
  %kprx_include(file) - include one demo program relative to &kprx_src.
  Uses a new fileref each call so nested includes do not collide.
----------------------------------------------------------------------------*/
%macro kprx_include(file);
  %local fr;
  %if %length(&kprx_src) = 0 %then %do;
    %put ERROR: KPRX: kprx_src is not set. Set it to a folder or a pinned GitHub raw URL prefix.;
    %return;
  %end;
  %if %sysfunc(prxmatch(/^[A-Za-z0-9_\/.\-]+\.sas$/, &file)) = 0 %then %do;
    %put ERROR: KPRX: refused to include unexpected file name &file..;
    %return;
  %end;
  %let kprx_inc_n = %eval(&kprx_inc_n + 1);
  %let fr = kpi&kprx_inc_n;
  %if %index(%lowcase(&kprx_src), https://) = 1 %then %do;
    filename &fr url "&kprx_src/&file";
  %end;
  %else %do;
    filename &fr "&kprx_src/&file";
  %end;
  %put NOTE: KPRX: including &kprx_src/&file;
  %include &fr;
%mend kprx_include;

/* Note: an included file runs while %kprx_include is still active, so any
   macro variable it must share with later code is declared %global first. */
