/*============================================================================
  Program : analyze_spending_drivers.sas
  Purpose : Fixed-order price-volume-mix (PVM) decomposition of the
            actual-minus-comparator spending difference, by drug and
            category, with a separate exception / convention report
            (Scene 1, step 2).
  Macro   : %kprx_pvm(month=YYYY-MM, comparator=budget, inlib=kprx,
                      outlib=kprx, out=pvm, tol=0.005)
  Inputs  : &inlib..RX_DRUG_MONTH
  Outputs : &outlib..&out._DRUG        one row per drug (NDC) in the month
            &outlib..&out._CATEGORY    one row per category
            &outlib..&out._TOTAL       report total (sum of categories)
            &outlib..&out._EXCEPTIONS  entrant / exit / zero-quantity /
                                       non-decomposable records, with
                                       observed-versus-assigned price flags
            &outlib..&out._EXC_SUMMARY counts and dollars by reason code
            &outlib..&out._CHECKS      reconciliation checks (PASS/FAIL)
            Macro variable KPRX_PVM_STATUS:
              PASS                  all checks pass, all categories decomposed
              PASS_WITH_EXCEPTIONS  checks pass; some categories could not be
                                    decomposed and are reported separately
              FAIL                  a check failed: do not interpret results
  Method  : Within each category with comparable units and positive
            comparator and actual total quantity:
              Q0 = sum q0_i, Q1 = sum q1_i, s0_i = q0_i/Q0, s1_i = q1_i/Q1
              volume_i = (Q1 - Q0) * s0_i * p0_i
              mix_i    = Q1 * (s1_i - s0_i) * p0_i
              price_i  = Q1 * s1_i * (p1_i - p0_i)
            Fixed order: volume, then mix, then price. Drug effects add to
            q1_i*p1_i - q0_i*p0_i; category components are sums of drug
            components; report totals are sums of category components.
            p0_i = comparator spend / quantity, p1_i = actual spend / quantity.
  Conventions (always flagged, never labelled as observed prices):
            ENTRANT_NO_BASELINE / ZERO_QTY_BASELINE : p0_i := p1_i
            EXIT_NO_ACTUAL      / ZERO_QTY_ACTUAL   : p1_i := p0_i
            These put the product's change into volume/mix, not price.
  Non-decomposable (category excluded from PVM totals, dollars disclosed):
            negative quantity or spend, missing quantity, missing spend
            (its difference is then unknown and the run FAILS), spend with zero quantity, unit mismatch,
            more than one unit in a category, category Q0 = 0 or Q1 = 0,
            duplicate drug keys.
  Notes   : Arithmetic attribution only. The components depend on the
            chosen order and do not establish clinical or business causes.
            Full precision is kept; round only for display.
============================================================================*/

%macro kprx_pvm(month=, comparator=budget, inlib=kprx, outlib=kprx, out=pvm,
                tol=0.005);
  %global kprx_pvm_status;
  %local mdt n_dup;
  %let kprx_pvm_status = FAIL;

  %if %sysfunc(prxmatch(/^\d{4}-(0[1-9]|1[0-2])$/, &month)) = 0 %then %do;
    %put ERROR: KPRX: month must be YYYY-MM. Received: &month;
    %return;
  %end;
  %if %sysfunc(prxmatch(/^[a-z_]+$/, &comparator)) = 0 %then %do;
    %put ERROR: KPRX: comparator must be a lowercase word. Received: &comparator;
    %return;
  %end;
  %let mdt = %sysfunc(inputn(&month.-01, yymmdd10.));

  /*--- 1. Split comparator (0) and actual (1) rows; detect duplicate keys */
  data work._pv_b(rename=(quantity=q0 spend=spend0 unit=unit0))
       work._pv_a(rename=(quantity=q1 spend=spend1 unit=unit1));
    set &inlib..rx_drug_month(where=(month = &mdt and scenario in ("&comparator", 'actual'))
        keep=scenario month category_code category gpi10 gpi14 ndc drug_label unit quantity spend);
    if scenario = "&comparator" then output work._pv_b;
    else output work._pv_a;
    drop scenario month;
  run;
  proc sql noprint;
    select (select count(*) - count(distinct catx('|', category_code, gpi14, ndc)) from work._pv_b)
         + (select count(*) - count(distinct catx('|', category_code, gpi14, ndc)) from work._pv_a)
      into :n_dup trimmed from sashelp.class(obs=1);
  quit;
  proc sort data=work._pv_b; by category_code gpi14 ndc; run;
  proc sort data=work._pv_a; by category_code gpi14 ndc; run;

  /*--- 2. Drug-level pairing, price observation flags and conventions */
  data work._pv_drug;
    merge work._pv_b(in=inb) work._pv_a(in=ina);
    by category_code gpi14 ndc;
    length reason_code $24 p0_source p1_source $10 unit $8;
    has_comparator_row = inb;
    has_actual_row     = ina;
    if not inb then do; q0 = 0; spend0 = 0; end;
    if not ina then do; q1 = 0; spend1 = 0; end;
    unit = coalescec(unit1, unit0);
    nondecomposable = 0;
    reason_code = '';
    p0 = .; p1 = .;
    p0_source = ''; p1_source = '';

    if (inb and missing(q0)) or (ina and missing(q1)) then do;
      nondecomposable = 1; reason_code = 'MISSING_QUANTITY';
    end;
    else if missing(spend0) or missing(spend1) then do;
      nondecomposable = 1; reason_code = 'MISSING_PRICE';
    end;
    else if q0 < 0 or q1 < 0 or spend0 < 0 or spend1 < 0 then do;
      nondecomposable = 1; reason_code = 'NEGATIVE_VALUE';
    end;
    else if (q0 = 0 and coalesce(spend0, 0) ne 0) or (q1 = 0 and coalesce(spend1, 0) ne 0) then do;
      nondecomposable = 1; reason_code = 'SPEND_WITHOUT_QUANTITY';
    end;
    else if inb and ina and unit0 ne unit1 then do;
      nondecomposable = 1; reason_code = 'UNIT_MISMATCH';
    end;

    if not nondecomposable then do;
      if q0 > 0 then do; p0 = spend0 / q0; p0_source = 'OBSERVED'; end;
      if q1 > 0 then do; p1 = spend1 / q1; p1_source = 'OBSERVED'; end;
      if q0 = 0 and q1 > 0 then do;
        p0 = p1; p0_source = 'ASSIGNED';
        reason_code = ifc(inb, 'ZERO_QTY_BASELINE', 'ENTRANT_NO_BASELINE');
      end;
      else if q1 = 0 and q0 > 0 then do;
        p1 = p0; p1_source = 'ASSIGNED';
        reason_code = ifc(ina, 'ZERO_QTY_ACTUAL', 'EXIT_NO_ACTUAL');
      end;
      else if q0 = 0 and q1 = 0 then do;
        p0 = 0; p1 = 0; p0_source = 'NOT_NEEDED'; p1_source = 'NOT_NEEDED';
        reason_code = 'ZERO_QTY_BOTH';
      end;
    end;
    delta = spend1 - spend0;            /* missing when either spend is unknown */
  run;

  /*--- 3. Category totals and decomposability */
  proc sql;
    create table work._pv_cat as
    select category_code, max(category) as category length=40,
           sum(q0) as q0_total, sum(q1) as q1_total,
           sum(spend0) as comparator_spend, sum(spend1) as actual_spend,
           sum(delta) as delta,
           sum(nondecomposable) as n_nondecomposable_rows,
           count(distinct unit) as n_units
    from work._pv_drug
    group by category_code;
  quit;

  data work._pv_cat;
    set work._pv_cat;
    length pvm_status $20 pvm_reason $24;
    if &n_dup > 0 then do; pvm_status = 'NON_DECOMPOSABLE'; pvm_reason = 'DUPLICATE_KEYS'; end;
    else if n_nondecomposable_rows > 0 then do; pvm_status = 'NON_DECOMPOSABLE'; pvm_reason = 'RECORD_EXCEPTION'; end;
    else if n_units > 1 then do; pvm_status = 'NON_DECOMPOSABLE'; pvm_reason = 'UNIT_INCONSISTENT'; end;
    else if q0_total <= 0 then do; pvm_status = 'NON_DECOMPOSABLE'; pvm_reason = 'ZERO_COMPARATOR_QTY'; end;
    else if q1_total <= 0 then do; pvm_status = 'NON_DECOMPOSABLE'; pvm_reason = 'ZERO_ACTUAL_QTY'; end;
    else do; pvm_status = 'DECOMPOSED'; pvm_reason = ''; end;
  run;

  /*--- 4. Drug components (decomposed categories only) */
  proc sort data=work._pv_drug; by category_code; run;
  data &outlib..&out._drug;
    merge work._pv_drug work._pv_cat(keep=category_code q0_total q1_total pvm_status pvm_reason);
    by category_code;
    length month_key $7 comparator $16;
    month_key = "&month"; comparator = "&comparator";
    if pvm_status = 'DECOMPOSED' then do;
      s0 = q0 / q0_total;
      s1 = q1 / q1_total;
      volume_effect = (q1_total - q0_total) * s0 * p0;
      mix_effect    = q1_total * (s1 - s0) * p0;
      price_effect  = q1_total * s1 * (p1 - p0);
      recon_diff    = volume_effect + mix_effect + price_effect - delta;
    end;
    else call missing(s0, s1, volume_effect, mix_effect, price_effect, recon_diff);
    format spend0 spend1 delta volume_effect mix_effect price_effect dollar18.2
           p0 p1 dollar14.4 s0 s1 8.6 recon_diff 12.8;
    label q0 = 'Comparator quantity' q1 = 'Actual quantity'
          spend0 = 'Comparator spend' spend1 = 'Actual spend'
          p0 = 'Comparator unit price used (see p0_source)'
          p1 = 'Actual unit price used (see p1_source)'
          p0_source = 'OBSERVED, ASSIGNED (convention) or NOT_NEEDED'
          p1_source = 'OBSERVED, ASSIGNED (convention) or NOT_NEEDED'
          delta = 'Actual minus comparator spend'
          volume_effect = 'Volume effect (fixed order: volume, mix, price)'
          mix_effect = 'Mix effect' price_effect = 'Price effect';
    drop q0_total q1_total;
  run;

  proc sql;
    create table &outlib..&out._category as
    select "&month" as month_key length=7, "&comparator" as comparator length=16,
           c.category_code, c.category, c.pvm_status, c.pvm_reason,
           c.comparator_spend format=dollar18.2, c.actual_spend format=dollar18.2,
           c.delta format=dollar18.2,
           c.q0_total, c.q1_total,
           case when c.q0_total > 0 then c.comparator_spend / c.q0_total else . end
             as avg_price_comparator format=dollar14.4,
           case when c.q1_total > 0 then c.actual_spend / c.q1_total else . end
             as avg_price_actual format=dollar14.4,
           sum(d.volume_effect) as volume_effect format=dollar18.2,
           sum(d.mix_effect)    as mix_effect    format=dollar18.2,
           sum(d.price_effect)  as price_effect  format=dollar18.2,
           case when c.pvm_status = 'DECOMPOSED'
                then calculated volume_effect + calculated mix_effect
                   + calculated price_effect - c.delta else . end as recon_diff format=12.8,
           c.n_nondecomposable_rows, c.n_units
    from work._pv_cat as c left join &outlib..&out._drug as d
         on c.category_code = d.category_code
    group by c.category_code, c.category, c.pvm_status, c.pvm_reason, c.comparator_spend,
             c.actual_spend, c.delta, c.q0_total, c.q1_total, c.n_nondecomposable_rows, c.n_units
    order by c.category_code;

    create table &outlib..&out._total as
    select "&month" as month_key length=7, "&comparator" as comparator length=16,
           sum(comparator_spend) as comparator_spend format=dollar18.2,
           sum(actual_spend)     as actual_spend     format=dollar18.2,
           sum(delta)            as total_delta      format=dollar18.2,
           sum(case when pvm_status = 'DECOMPOSED' then delta else 0 end)
             as decomposed_delta format=dollar18.2,
           sum(case when pvm_status ne 'DECOMPOSED' then delta else 0 end)
             as non_decomposed_delta format=dollar18.2,
           sum(volume_effect) as volume_effect format=dollar18.2,
           sum(mix_effect)    as mix_effect    format=dollar18.2,
           sum(price_effect)  as price_effect  format=dollar18.2,
           sum(pvm_status = 'DECOMPOSED') as n_categories_decomposed,
           sum(pvm_status ne 'DECOMPOSED') as n_categories_non_decomposed
    from &outlib..&out._category;
  quit;

  /*--- 5. Exception / convention report (separate output) */
  data &outlib..&out._exceptions;
    set &outlib..&out._drug;
    where reason_code ne '' or pvm_status ne 'DECOMPOSED';
    length exception_reason $24 assigned_price_side $10 decomposition_status $20;
    exception_reason = coalescec(reason_code, pvm_reason);
    p0_observed = (p0_source = 'OBSERVED');
    p1_observed = (p1_source = 'OBSERVED');
    assigned_price_side = ifc(p0_source = 'ASSIGNED', 'COMPARATOR',
                          ifc(p1_source = 'ASSIGNED', 'ACTUAL', 'NONE'));
    assigned_price_value = ifn(p0_source = 'ASSIGNED', p0, ifn(p1_source = 'ASSIGNED', p1, .));
    affected_spend = max(spend0, spend1);
    contributed_delta = delta;
    decomposition_status = ifc(pvm_status = 'DECOMPOSED', 'INCLUDED_IN_PVM', 'EXCLUDED_FROM_PVM');
    format assigned_price_value dollar14.4 affected_spend contributed_delta dollar18.2;
    label p0_observed = 'Comparator price observed (1) or not (0)'
          p1_observed = 'Actual price observed (1) or not (0)'
          assigned_price_side = 'Which side received a conventionally assigned price'
          assigned_price_value = 'Conventionally assigned unit price (NOT observed)'
          affected_spend = 'Larger of comparator and actual spend for the record'
          contributed_delta = 'Record contribution to actual minus comparator';
    keep month_key comparator category_code gpi14 ndc drug_label has_comparator_row
         has_actual_row q0 q1 spend0 spend1 p0_observed p1_observed p0_source p1_source
         assigned_price_side assigned_price_value exception_reason pvm_status
         decomposition_status affected_spend contributed_delta volume_effect mix_effect
         price_effect;
  run;

  proc sql;
    create table &outlib..&out._exc_summary as
    select "&month" as month_key length=7, exception_reason, decomposition_status,
           count(*) as n_records,
           sum(affected_spend) as affected_spend format=dollar18.2,
           sum(contributed_delta) as contributed_delta format=dollar18.2
    from &outlib..&out._exceptions
    group by exception_reason, decomposition_status;
  quit;

  /*--- 6. Reconciliation checks */
  proc sql noprint;
    create table work._pv_chk1 as
    select max(abs(recon_diff)) as max_drug_diff,
           sum(p0_source = 'ASSIGNED' and has_comparator_row and q0 > 0) +
           sum(p1_source = 'ASSIGNED' and has_actual_row and q1 > 0) as n_assigned_but_observable
    from &outlib..&out._drug;
    create table work._pv_chk2 as
    select max(abs(recon_diff)) as max_cat_diff,
           abs(sum(case when pvm_status = 'DECOMPOSED' then (q1_total - q0_total) * avg_price_comparator else 0 end)
               - coalesce(sum(volume_effect), 0)) as volume_identity_diff
    from &outlib..&out._category;
  quit;

  data &outlib..&out._checks(keep=check_name abs_difference tolerance result);
    length check_name $56 result $4;
    merge work._pv_chk1 work._pv_chk2 &outlib..&out._total;
    tolerance = &tol;
    check_name = 'no_duplicate_drug_keys';
    abs_difference = &n_dup; tolerance = 0;
    result = ifc(abs_difference = 0, 'PASS', 'FAIL'); output;
    tolerance = &tol;
    check_name = 'drug_volume_mix_price_sum_to_drug_delta';
    abs_difference = coalesce(max_drug_diff, 0);
    result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'category_components_sum_to_category_delta';
    abs_difference = coalesce(max_cat_diff, 0);
    result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'category_volume_equals_(Q1-Q0)*P0';
    abs_difference = volume_identity_diff;
    result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'report_components_sum_to_decomposed_delta';
    abs_difference = abs(sum(volume_effect, mix_effect, price_effect, 0) - decomposed_delta);
    result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'decomposed_plus_excluded_equals_total_delta';
    abs_difference = abs(decomposed_delta + non_decomposed_delta - total_delta);
    result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'total_delta_equals_actual_minus_comparator';
    abs_difference = abs(total_delta - (actual_spend - comparator_spend));
    result = ifc(n(abs_difference) and abs_difference <= tolerance, 'PASS', 'FAIL'); output;
    check_name = 'no_observable_price_replaced_by_convention';
    abs_difference = n_assigned_but_observable; tolerance = 0;
    result = ifc(abs_difference = 0, 'PASS', 'FAIL'); output;
  run;

  proc sql noprint;
    select case when sum(c.result = 'FAIL') > 0 then 'FAIL'
                when max(t.n_categories_non_decomposed) > 0 then 'PASS_WITH_EXCEPTIONS'
                else 'PASS' end
      into :kprx_pvm_status trimmed
    from &outlib..&out._checks as c, &outlib..&out._total as t;
  quit;

  proc datasets lib=work nolist; delete _pv_:; quit;
  %put NOTE: KPRX: PVM for &month vs &comparator finished. Status=&kprx_pvm_status;
%mend kprx_pvm;
