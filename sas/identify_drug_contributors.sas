/*============================================================================
  Program : identify_drug_contributors.sas
  Purpose : Rank GPI-14 and NDC contributors to the spending difference and
            to each PVM component for one category or all categories
            (Scene 1, step 3).
  Macro   : %kprx_drug_contributors(category=, top_n=10, pvmlib=kprx,
                                    pvm=pvm, outlib=kprx, out=contrib)
  Inputs  : &pvmlib..&pvm._DRUG and &pvmlib..&pvm._CATEGORY, produced by
            %kprx_pvm for the same month and comparator
  Outputs : &outlib..&out._NDC     NDC rows with ranks (all rows, plus flag
                                   in_top_n)
            &outlib..&out._GPI14   GPI-14 roll-up with ranks
            &outlib..&out._CHECKS  roll-up reconciliation (PASS/FAIL)
            Macro variable KPRX_CONTRIB_STATUS = PASS or FAIL
  Ranking : rank_delta = 1 for the largest absolute dollar difference.
            Ties are broken by NDC (or GPI-14) in ascending order, so the
            same data always gives the same order; tie_with_previous = 1
            marks rows whose absolute value equals the row above.
            Component ranks (volume, mix, price) are also by absolute value.
  Notes   : Rows from categories that could not be decomposed keep their
            dollar difference but have missing components.
============================================================================*/

/* Helper: stable rank by a descending value, ties broken by key */
%macro _dc_rank(ds, key, var, rankvar);
  proc sort data=&ds; by descending &var &key; run;
  data &ds;
    set &ds;
    retain _prev;
    &rankvar = _n_;
    %if &rankvar = rank_delta %then %do;
      tie_with_previous = (_n_ > 1 and &var = _prev);
    %end;
    _prev = &var;
    drop _prev;
  run;
%mend _dc_rank;

%macro kprx_drug_contributors(category=, top_n=10, pvmlib=kprx, pvm=pvm,
                              outlib=kprx, out=contrib, tol=0.005);
  %global kprx_contrib_status;
  %local catwhere;
  %let kprx_contrib_status = FAIL;

  %if %length(&category) > 0 %then %do;
    %if %sysfunc(prxmatch(/^[A-Z0-9_]{1,5}$/, &category)) = 0 %then %do;
      %put ERROR: KPRX: category must be a category code such as GLP1. Received: &category;
      %return;
    %end;
    %let catwhere = where category_code = "&category";
  %end;
  %if %sysfunc(prxmatch(/^\d{1,2}$/, &top_n)) = 0 %then %do;
    %put ERROR: KPRX: top_n must be a whole number from 1 to 99. Received: &top_n;
    %return;
  %end;

  data work._dc_ndc;
    set &pvmlib..&pvm._drug;
    &catwhere;
    abs_delta  = abs(delta);
    abs_volume = abs(volume_effect);
    abs_mix    = abs(mix_effect);
    abs_price  = abs(price_effect);
  run;

  %_dc_rank(work._dc_ndc, ndc, abs_price,  rank_price)
  %_dc_rank(work._dc_ndc, ndc, abs_mix,    rank_mix)
  %_dc_rank(work._dc_ndc, ndc, abs_volume, rank_volume)
  %_dc_rank(work._dc_ndc, ndc, abs_delta,  rank_delta)

  data &outlib..&out._ndc;
    set work._dc_ndc;
    in_top_n = (rank_delta <= &top_n);
    label rank_delta = 'Rank by absolute dollar difference (1 = largest)'
          rank_volume = 'Rank by absolute volume effect'
          rank_mix = 'Rank by absolute mix effect'
          rank_price = 'Rank by absolute price effect'
          tie_with_previous = 'Same absolute difference as the row above';
    drop abs_:;
  run;

  proc sql;
    create table work._dc_gpi as
    select month_key, comparator, category_code, gpi14,
           min(drug_label) as first_drug_label length=40,
           count(*) as n_ndc,
           sum(spend0) as comparator_spend format=dollar18.2,
           sum(spend1) as actual_spend format=dollar18.2,
           sum(delta) as delta format=dollar18.2,
           sum(volume_effect) as volume_effect format=dollar18.2,
           sum(mix_effect) as mix_effect format=dollar18.2,
           sum(price_effect) as price_effect format=dollar18.2,
           abs(calculated delta) as abs_delta
    from work._dc_ndc
    group by month_key, comparator, category_code, gpi14;
  quit;
  %_dc_rank(work._dc_gpi, gpi14, abs_delta, rank_delta)
  data &outlib..&out._gpi14;
    set work._dc_gpi;
    in_top_n = (rank_delta <= &top_n);
    drop abs_delta;
  run;

  /* Roll-up checks: NDC -> GPI-14 -> category must agree with PVM category */
  proc sql;
    create table work._dc_c1 as
    select category_code, sum(delta) as d, sum(volume_effect) as v,
           sum(mix_effect) as m, sum(price_effect) as p
    from &outlib..&out._gpi14 group by category_code;
    create table work._dc_c2 as
    select a.category_code,
           abs(a.d - b.delta) as diff_delta,
           abs(coalesce(a.v, 0) - coalesce(b.volume_effect, 0))
         + abs(coalesce(a.m, 0) - coalesce(b.mix_effect, 0))
         + abs(coalesce(a.p, 0) - coalesce(b.price_effect, 0)) as diff_components
    from work._dc_c1 as a inner join &pvmlib..&pvm._category as b
         on a.category_code = b.category_code;
  quit;

  data &outlib..&out._checks(keep=check_name abs_difference tolerance result);
    length check_name $56 result $4;
    set work._dc_c2 end=eof;
    retain md 0 mc 0 n 0;
    md = max(md, diff_delta); mc = max(mc, diff_components); n + 1;
    if eof then do;
      tolerance = &tol;
      check_name = 'gpi14_rollup_delta_equals_category_delta';
      abs_difference = md; result = ifc(md <= &tol, 'PASS', 'FAIL'); output;
      check_name = 'gpi14_rollup_components_equal_category';
      abs_difference = mc; result = ifc(mc <= &tol, 'PASS', 'FAIL'); output;
      check_name = 'categories_found';
      abs_difference = n; tolerance = 1; result = ifc(n >= 1, 'PASS', 'FAIL'); output;
    end;
  run;

  proc sql noprint;
    select ifc(count(*) > 0 and sum(result = 'FAIL') = 0, 'PASS', 'FAIL')
      into :kprx_contrib_status trimmed from &outlib..&out._checks;
  quit;

  proc datasets lib=work nolist; delete _dc_:; quit;
  %put NOTE: KPRX: drug contributors (category=&category) finished. Status=&kprx_contrib_status;
%mend kprx_drug_contributors;
