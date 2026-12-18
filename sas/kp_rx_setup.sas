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

/*----------------------------------------------------------------------------
  %kprx_verify_approved - confirm that the Scene 1 programs in &kprx_src
  match the approved, tested version before they are used.
    mode=CHECK (default): compares each file's content digest with
              demo/approved/approved_versions.txt in the same project folder
              and sets KPRX_APPROVED_STATUS = CONFIRMED or NOT_CONFIRMED.
    mode=PRINT: writes the digests to the log (used to create that list).
  Digest: MD5 chained line by line over the file text, ignoring carriage
  returns and leading/trailing blanks on each line (so Windows/Linux line
  endings and indentation do not matter; any other change does).
  The check covers the files on disk when the coordinator is loaded.
----------------------------------------------------------------------------*/
%macro kprx_verify_approved(mode=CHECK,
  files=kp_rx_setup.sas run_spending_investigation.sas calculate_variances.sas
        analyze_spending_drivers.sas identify_drug_contributors.sas);
  %global kprx_approved_status kprx_approved_label;
  %local i f n_exp n_ok n_files repo is_url;
  %let kprx_approved_status = NOT_CONFIRMED;
  %let kprx_approved_label = ;
  %let is_url = %eval(%index(%lowcase(&kprx_src), https://) = 1);
  %let repo = %substr(&kprx_src, 1, %eval(%length(&kprx_src) - 4));   /* strip /sas */
  %let n_files = %sysfunc(countw(&files, %str( )));

  proc datasets lib=work nolist nowarn; delete _kva_act; quit;
  %do i = 1 %to &n_files;
    %let f = %scan(&files, &i, %str( ));
    %if &is_url %then %do; filename _kvf url "&kprx_src/&f"; %end;
    %else %do; filename _kvf "&kprx_src/&f"; %end;
    data work._kva_one(keep=file digest n_lines);
      length file $64 digest $32 line $32767;
      retain digest '' n_lines 0;
      infile _kvf lrecl=32767 length=len end=eof;
      input line $varying32767. len;
      line = compress(line, '0D'x);
      digest = put(md5(cats(digest, '|', line)), $hex32.);
      n_lines + 1;
      file = "&f";
      if eof then output;
    run;
    proc append base=work._kva_act data=work._kva_one force; run;
    filename _kvf clear;
  %end;

  %if &mode = PRINT %then %do;
    data _null_;
      set work._kva_act;
      putlog 'KPRXDIGEST|' file +(-1) '|' digest +(-1) '|' n_lines;
    run;
    proc datasets lib=work nolist nowarn; delete _kva_:; quit;
    %return;
  %end;

  /* Approved list: lines "label|<text>" and "<file>|<digest>|<lines>" */
  %if &is_url %then %do; filename _kvm url "&repo/demo/approved/approved_versions.txt"; %end;
  %else %do;
    %if %sysfunc(fileexist(&repo/demo/approved/approved_versions.txt)) = 0 %then %do;
      %put ERROR: KPRX: Approved version NOT confirmed: &repo/demo/approved/approved_versions.txt not found. The investigation will not run.;
      data work.kprx_version_check; length file $64 result $9; set work._kva_act(keep=file); result = 'NO_LIST'; run;
      proc datasets lib=work nolist nowarn; delete _kva_:; quit;
      %return;
    %end;
    filename _kvm "&repo/demo/approved/approved_versions.txt";
  %end;
  data work._kva_exp(keep=file exp_digest exp_lines);
    length file $64 exp_digest $32 rec $256;
    infile _kvm lrecl=256 truncover;
    input rec $char256.;
    rec = compress(rec, '0D'x);
    if rec = '' or rec =: '#' then delete;
    if scan(rec, 1, '|') = 'label' then do;
      call symputx('kprx_approved_label', scan(rec, 2, '|'), 'G');
      delete;
    end;
    file = scan(rec, 1, '|');
    exp_digest = upcase(scan(rec, 2, '|'));
    exp_lines = input(scan(rec, 3, '|'), ?? best12.);
  run;
  filename _kvm clear;

  proc sql noprint;
    create table work.kprx_version_check as
    select coalesce(a.file, e.file) as file length=64, e.exp_digest, a.digest as actual_digest,
           e.exp_lines, a.n_lines as actual_lines,
           ifc(a.digest = e.exp_digest and a.digest ne '', 'MATCH', 'DIFFERENT') as result length=9
    from work._kva_act as a full join work._kva_exp as e on a.file = e.file;
    select count(*) into :n_exp trimmed from work._kva_exp;
    select count(*) into :n_ok trimmed from work.kprx_version_check where result = 'MATCH';
  quit;

  %if &n_exp = &n_files and &n_ok = &n_files %then %let kprx_approved_status = CONFIRMED;

  data _null_;
    set work.kprx_version_check;
    putlog 'NOTE: KPRX: version check ' result $9. ' ' file;
  run;
  %if &kprx_approved_status = CONFIRMED %then %do;
    %put NOTE: KPRX: Approved version &kprx_approved_label confirmed: all &n_files programs match.;
  %end;
  %else %do;
    %put ERROR: KPRX: Approved version NOT confirmed (&n_ok of &n_files programs match the approved list). The investigation will not run.;
  %end;
  proc datasets lib=work nolist nowarn; delete _kva_:; quit;
%mend kprx_verify_approved;
