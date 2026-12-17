/*============================================================================
  Program : validate_analysis.sas
  Purpose : Independent tests of the Scene 1 financial routines.
            A. Fixture cases with hand-calculated expected values
               (pure price, pure volume, pure mix, combined, entrant/exit,
               zero total quantity, inconsistent units, missing price,
               negative net variance, zero net variance, duplicate keys,
               tied rankings).
            B. Independent closed-form recalculation of category PVM on the
               canonical data for every month that has a budget and actuals,
               written in PROC SQL without using the PVM program.
            C. Failure gating: the coordinator must return FAIL for the
               missing-price and duplicate-key fixtures and PASS for a
               clean fixture.
  Inputs  : KPRX.RX_DRUG_MONTH (canonical data); fixtures are built here
            in WORK. Requires kp_rx_setup.sas and kprx_src.
  Outputs : KPRX.VALIDATION_ANALYSIS  one row per test (PASS/FAIL)
            Macro variable KPRX_VALIDATE_STATUS = PASS or FAIL
  Notes   : Expected fixture values were calculated by hand from the
            method in KP_RX_DEMO_BUILD.md section 4.3, not by this code.
            Tolerance for fixtures is 0.000001 dollars; for the canonical
            closed-form comparison it is 0.005 dollars.
============================================================================*/

%kprx_include(run_spending_investigation.sas)

%global kprx_validate_status;
%let kprx_validate_status = FAIL;

/*----------------------------------------------------------------------------
  A1. Fixture data. Each case is its own month: case n = 2030-nn.
      scenario b = budget (comparator), a = actual. Prices = spend/quantity.
----------------------------------------------------------------------------*/
data work.rx_drug_month;
  infile datalines dlm='|' dsd truncover;
  length scenario $8 month_key $7 category_code $5 category $40 gpi10 $10
         gpi14 $14 ndc $11 drug_label $40 unit $6 sc $1;
  input case sc $ category_code $ ndc $ unit $ quantity spend;
  scenario = ifc(sc = 'b', 'budget', 'actual');
  month = mdy(case, 1, 2030);
  month_key = put(month, yymmd7.);
  category = cats('Fixture category ', category_code);
  gpi14 = cats('FX', category_code, ndc);
  gpi10 = substr(gpi14, 1, 10);
  drug_label = cats('Fixture drug ', ndc);
  format month yymmd7.;
  drop sc;
datalines;
1|b|X|A|RX30|100|1000
1|b|X|B|RX30|50|1000
1|a|X|A|RX30|100|1200
1|a|X|B|RX30|50|1000
2|b|X|A|RX30|100|1000
2|b|X|B|RX30|50|1000
2|a|X|A|RX30|120|1200
2|a|X|B|RX30|60|1200
3|b|X|A|RX30|100|1000
3|b|X|B|RX30|50|1000
3|a|X|A|RX30|50|500
3|a|X|B|RX30|100|2000
4|b|X|A|RX30|100|1000
4|b|X|B|RX30|50|1000
4|a|X|A|RX30|90|990
4|a|X|B|RX30|80|1680
5|b|X|A|RX30|100|1000
5|b|X|B|RX30|50|1000
5|b|X|C|RX30|50|1500
5|a|X|A|RX30|100|1000
5|a|X|B|RX30|50|1000
5|a|X|D|RX30|50|2000
6|b|X|A|RX30|100|1000
6|a|X|A|RX30|0|0
6|b|Y|E|RX30|10|100
6|a|Y|E|RX30|10|110
7|b|X|A|RX30|100|1000
7|b|X|B|ML|50|1000
7|a|X|A|RX30|100|1000
7|a|X|B|ML|50|1100
8|b|X|A|RX30|100|1000
8|a|X|A|RX30|100|
9|b|X|A|RX30|100|1000
9|b|X|B|RX30|50|1000
9|a|X|A|RX30|100|900
9|a|X|B|RX30|40|800
10|b|X|A|RX30|100|1000
10|b|X|B|RX30|50|1000
10|a|X|A|RX30|250|2500
10|a|X|B|RX30|0|0
10|b|Y|C|RX30|100|1000
10|a|Y|C|RX30|100|500
11|b|X|A|RX30|100|1000
11|b|X|A|RX30|100|1000
11|a|X|A|RX30|100|1000
12|b|X|A|RX30|100|1000
12|b|X|B|RX30|100|1000
12|a|X|A|RX30|110|1100
12|a|X|B|RX30|110|1100
;
run;

proc sql;
  create table work.rx_monthly_history as
  select month, sum(spend) as actual_spend format=dollar18.2
  from work.rx_drug_month where scenario = 'actual' group by month;
quit;

/*----------------------------------------------------------------------------
  A2. Expected values (calculated by hand)
----------------------------------------------------------------------------*/
data work._va_exp_status;
  infile datalines dlm='|' dsd truncover;
  length expected_status $24 description $60;
  input case expected_status $ description $;
datalines;
1|PASS|Pure price change
2|PASS|Pure volume change
3|PASS|Pure mix shift
4|PASS|Combined volume, mix and price
5|PASS|Entrant and exit with assigned prices
6|PASS_WITH_EXCEPTIONS|Zero actual total quantity in one category
7|PASS_WITH_EXCEPTIONS|Inconsistent dispensing units in a category
8|FAIL|Missing actual price (spend) with positive quantity
9|PASS|Negative net variance
10|PASS|Zero net variance with zero-quantity actual row
11|FAIL|Duplicate drug keys
12|PASS|Tied drug contributions
;
run;

data work._va_exp_cat;
  infile datalines dlm='|' dsd truncover;
  length category_code $5 expected_cat_status $20 expected_reason $24;
  input case category_code $ expected_cat_status $ expected_reason $
        exp_delta exp_volume exp_mix exp_price;
datalines;
1|X|DECOMPOSED||200|0|0|200
2|X|DECOMPOSED||400|400|0|0
3|X|DECOMPOSED||500|0|500|0
4|X|DECOMPOSED||670|266.666666667|233.333333333|170
5|X|DECOMPOSED||500|0|500|0
6|X|NON_DECOMPOSABLE|ZERO_ACTUAL_QTY|-1000|.|.|.
6|Y|DECOMPOSED||10|0|0|10
7|X|NON_DECOMPOSABLE|UNIT_INCONSISTENT|100|.|.|.
8|X|NON_DECOMPOSABLE|RECORD_EXCEPTION|.|.|.|.
9|X|DECOMPOSED||-300|-133.333333333|-66.666666667|-100
10|X|DECOMPOSED||500|1333.333333333|-833.333333333|0
10|Y|DECOMPOSED||-500|0|0|-500
11|X|NON_DECOMPOSABLE|DUPLICATE_KEYS|.|.|.|.
12|X|DECOMPOSED||200|200|0|0
;
run;

data work._va_exp_drug;
  infile datalines dlm='|' dsd truncover;
  length ndc $11 exp_reason $24 exp_p0_source exp_p1_source $10;
  input case ndc $ exp_reason $ exp_p0_source $ exp_p1_source $ exp_p0 exp_p1
        exp_delta exp_volume exp_mix exp_price;
datalines;
4|A||OBSERVED|OBSERVED|10|11|-10|133.333333333|-233.333333333|90
4|B||OBSERVED|OBSERVED|20|21|680|133.333333333|466.666666667|80
5|C|EXIT_NO_ACTUAL|OBSERVED|ASSIGNED|30|30|-1500|0|-1500|0
5|D|ENTRANT_NO_BASELINE|ASSIGNED|OBSERVED|40|40|2000|0|2000|0
6|A|ZERO_QTY_ACTUAL|OBSERVED|ASSIGNED|10|10|-1000|.|.|.
8|A|MISSING_PRICE|||.|.|.|.|.|.
10|A||OBSERVED|OBSERVED|10|10|1500|666.666666667|833.333333333|0
10|B|ZERO_QTY_ACTUAL|OBSERVED|ASSIGNED|20|20|-1000|666.666666667|-1666.666666667|0
;
run;

/*----------------------------------------------------------------------------
  A3. Run the PVM routine on every fixture case
----------------------------------------------------------------------------*/
proc datasets lib=work nolist nowarn; delete _va_status _va_cats _va_drugs; quit;

%macro _va_run_fixtures;
  %local c m;
  %do c = 1 %to 12;
    %let m = 2030-%sysfunc(putn(&c, z2.));
    %kprx_pvm(month=&m, comparator=budget, inlib=work, outlib=work, out=fx&c)
    data work._va_s; length observed_status $24; case = &c; observed_status = "&kprx_pvm_status"; run;
    proc append base=work._va_status data=work._va_s force; run;
    data work._va_c; set work.fx&c._category; case = &c; run;
    proc append base=work._va_cats data=work._va_c force; run;
    data work._va_d; set work.fx&c._drug; case = &c; run;
    proc append base=work._va_drugs data=work._va_d force; run;
  %end;
%mend _va_run_fixtures;
%_va_run_fixtures

/* Tie ranking test on case 12: both drugs +$100; A must rank before B */
%kprx_drug_contributors(category=X, top_n=10, pvmlib=work, pvm=fx12, outlib=work, out=ct12)

/*----------------------------------------------------------------------------
  A4. Compare observed with expected
----------------------------------------------------------------------------*/
%let va_tol = 0.000001;

data work._va_r_status(keep=test_group test_id description expected observed abs_diff result);
  length test_group $24 test_id $40 description $80 expected observed $40 result $4;
  merge work._va_exp_status(in=e) work._va_status(in=o);
  by case;
  test_group = 'A_fixture_status';
  test_id = cats('case', put(case, z2.), '_pvm_status');
  expected = expected_status; observed = observed_status; abs_diff = .;
  result = ifc(e and o and expected = observed, 'PASS', 'FAIL');
run;

proc sort data=work._va_cats; by case category_code; run;
data work._va_r_cat(keep=test_group test_id description expected observed abs_diff result);
  length test_group $24 test_id $40 description $80 expected observed $40 result $4;
  merge work._va_exp_cat(in=e) work._va_cats(in=o keep=case category_code pvm_status pvm_reason
        delta volume_effect mix_effect price_effect);
  by case category_code;
  if not e then delete;
  test_group = 'A_fixture_category';
  base = cats('case', put(case, z2.), '_', category_code, '_');
  description = 'Category status and components versus hand calculation';
  test_id = cats(base, 'status');
  expected = catx(' ', expected_cat_status, expected_reason);
  observed = catx(' ', pvm_status, pvm_reason); abs_diff = .;
  result = ifc(o and expected = observed, 'PASS', 'FAIL'); output;
  array ex{4} exp_delta exp_volume exp_mix exp_price;
  array ob{4} delta volume_effect mix_effect price_effect;
  array nm{4} $8 _temporary_ ('delta' 'volume' 'mix' 'price');
  do i = 1 to 4;
    if i = 1 and ex{i} = . then continue;      /* delta unknown (missing price) or not defined (duplicate keys) */
    test_id = cats(base, nm{i});
    expected = ifc(ex{i} = ., 'missing', put(ex{i}, best16.));
    observed = ifc(ob{i} = ., 'missing', put(ob{i}, best16.));
    if ex{i} = . then do; abs_diff = .; result = ifc(ob{i} = ., 'PASS', 'FAIL'); end;
    else do; abs_diff = abs(ob{i} - ex{i}); result = ifc(n(abs_diff) and abs_diff <= &va_tol, 'PASS', 'FAIL'); end;
    output;
  end;
run;

proc sort data=work._va_drugs; by case ndc; run;
data work._va_r_drug(keep=test_group test_id description expected observed abs_diff result);
  length test_group $24 test_id $40 description $80 expected observed $40 result $4;
  merge work._va_exp_drug(in=e) work._va_drugs(in=o keep=case ndc reason_code p0_source p1_source
        p0 p1 delta volume_effect mix_effect price_effect);
  by case ndc;
  if not e then delete;
  test_group = 'A_fixture_drug';
  base = cats('case', put(case, z2.), '_ndc', ndc, '_');
  description = 'Drug reason code, price source and components versus hand calculation';
  test_id = cats(base, 'reason_and_price_source');
  expected = catx(' ', exp_reason, exp_p0_source, exp_p1_source);
  observed = catx(' ', reason_code, p0_source, p1_source); abs_diff = .;
  result = ifc(o and expected = observed, 'PASS', 'FAIL'); output;
  array ex{6} exp_p0 exp_p1 exp_delta exp_volume exp_mix exp_price;
  array ob{6} p0 p1 delta volume_effect mix_effect price_effect;
  array nm{6} $8 _temporary_ ('p0' 'p1' 'delta' 'volume' 'mix' 'price');
  do i = 1 to 6;
    test_id = cats(base, nm{i});
    expected = ifc(ex{i} = ., 'missing', put(ex{i}, best16.));
    observed = ifc(ob{i} = ., 'missing', put(ob{i}, best16.));
    if ex{i} = . then do; abs_diff = .; result = ifc(ob{i} = ., 'PASS', 'FAIL'); end;
    else do; abs_diff = abs(ob{i} - ex{i}); result = ifc(n(abs_diff) and abs_diff <= &va_tol, 'PASS', 'FAIL'); end;
    output;
  end;
run;

data work._va_r_tie(keep=test_group test_id description expected observed abs_diff result);
  length test_group $24 test_id $40 description $80 expected observed $40 result $4;
  set work.ct12_ndc end=eof;
  length obs_order $200;
  retain obs_order '';
  obs_order = catx(',', obs_order, cats(ndc, ':', rank_delta, ':', tie_with_previous));
  if eof then do;
    test_group = 'A_fixture_ranking';
    test_id = 'case12_stable_tie_order';
    description = 'Equal absolute contributions rank by NDC; second row flagged as tie';
    expected = 'A:1:0,B:2:1'; observed = obs_order; abs_diff = .;
    result = ifc(expected = observed, 'PASS', 'FAIL'); output;
  end;
run;

/* Exception report must never label an assigned price as observed */
proc sql;
  create table work._va_r_exc as
  select 'A_fixture_exceptions' as test_group length=24,
         'assigned_prices_not_labelled_observed' as test_id length=40,
         'Exception rows: assigned price side never has observed flag = 1' as description length=80,
         '0' as expected length=40,
         put(sum((assigned_price_side = 'COMPARATOR' and p0_observed = 1)
               + (assigned_price_side = 'ACTUAL' and p1_observed = 1)), best12. -l) as observed length=40,
         . as abs_diff,
         ifc(calculated observed = '0', 'PASS', 'FAIL') as result length=4
  from (select * from work.fx5_exceptions union all corr select * from work.fx10_exceptions
        union all corr select * from work.fx6_exceptions);
quit;

/*----------------------------------------------------------------------------
  B. Independent closed-form recalculation on the canonical data
     For each category:  P0 = S0/Q0,  X = sum_i q1_i * p0_i
       (p0_i := p1_i for entrants, so q1_i*p0_i = actual spend)
     volume = Q1*P0 - S0,  mix = X - Q1*P0,  price = S1 - X
----------------------------------------------------------------------------*/
proc sql noprint;
  select distinct month_key into :va_months separated by ' '
  from kprx.rx_drug_month
  where scenario = 'budget'
    and month in (select distinct month from kprx.rx_drug_month where scenario = 'actual')
  order by month_key;
quit;

proc datasets lib=work nolist nowarn; delete _va_canon; quit;
%macro _va_canonical;
  %local i m;
  %do i = 1 %to %sysfunc(countw(&va_months, %str( )));
    %let m = %scan(&va_months, &i, %str( ));
    %kprx_pvm(month=&m, comparator=budget, inlib=kprx, outlib=work, out=cn)
    %kprx_calc_variances(month=&m, comparator=budget, inlib=kprx, outlib=work, out=cv)
    proc sql;
      create table work._va_pairs as
      select coalesce(b.category_code, a.category_code) as category_code,
             coalesce(b.quantity, 0) as q0, coalesce(b.spend, 0) as s0,
             coalesce(a.quantity, 0) as q1, coalesce(a.spend, 0) as s1
      from (select * from kprx.rx_drug_month
            where month_key = "&m" and scenario = 'budget') as b
           full join
           (select * from kprx.rx_drug_month
            where month_key = "&m" and scenario = 'actual') as a
           on b.ndc = a.ndc;
      create table work._va_ind as
      select category_code, sum(q0) as Q0, sum(q1) as Q1, sum(s0) as S0, sum(s1) as S1,
             sum(case when q0 > 0 then q1 * s0 / q0 else s1 end) as X,
             calculated Q1 * calculated S0 / calculated Q0 - calculated S0 as ind_volume,
             calculated X - calculated Q1 * calculated S0 / calculated Q0 as ind_mix,
             calculated S1 - calculated X as ind_price,
             calculated S1 - calculated S0 as ind_delta
      from work._va_pairs group by category_code;
      create table work._va_cmp as
      select "&m" as month_key length=7, i.category_code,
             abs(i.ind_volume - c.volume_effect) as d_volume,
             abs(i.ind_mix - c.mix_effect) as d_mix,
             abs(i.ind_price - c.price_effect) as d_price,
             abs(i.ind_delta - c.delta) as d_delta,
             abs(i.ind_delta - v.dollar_variance) as d_variance_routine,
             "&kprx_pvm_status" as pvm_status length=24,
             "&kprx_var_status" as var_status length=24
      from work._va_ind as i
           inner join work.cn_category as c on i.category_code = c.category_code
           inner join work.cv_category as v on i.category_code = v.category_code;
    quit;
    proc append base=work._va_canon data=work._va_cmp force; run;
  %end;
%mend _va_canonical;
%_va_canonical

proc sql;
  create table work._va_r_canon as
  select 'B_canonical_closed_form' as test_group length=24,
         cats(month_key, '_all_categories') as test_id length=40,
         'Independent SQL closed form vs PVM routine; variance routine vs SQL delta'
           as description length=80,
         'max diff <= 0.005; statuses PASS' as expected length=40,
         catx(' ', put(max(max(d_volume, d_mix, d_price, d_delta, d_variance_routine)), best12.),
              max(pvm_status), max(var_status)) as observed length=40,
         max(max(d_volume, d_mix, d_price, d_delta, d_variance_routine)) as abs_diff,
         ifc(calculated abs_diff <= 0.005 and min(pvm_status) in ('PASS', 'PASS_WITH_EXCEPTIONS')
             and max(pvm_status) in ('PASS', 'PASS_WITH_EXCEPTIONS')
             and min(var_status) = 'PASS' and max(var_status) = 'PASS', 'PASS', 'FAIL') as result length=4
  from work._va_canon
  group by month_key;
quit;

/*----------------------------------------------------------------------------
  C. Failure gating through the approved coordinator
----------------------------------------------------------------------------*/
proc datasets lib=work nolist nowarn; delete _va_gate; quit;
%macro _va_gate(case, expected);
  %local m;
  %let m = 2030-%sysfunc(putn(&case, z2.));
  ods exclude all;
  %kprx_run_investigation(month=&m, comparator=budget, category=AUTO, top_n=5,
                          inlib=work, outlib=work)
  ods exclude none;
  data work._va_g(keep=test_group test_id description expected observed abs_diff result);
    length test_group $24 test_id $40 description $80 expected observed $40 result $4;
    test_group = 'C_failure_gating';
    test_id = cats('case', put(&case, z2.), '_coordinator_gate');
    description = 'Coordinator overall gate (FAIL must suppress interpretation)';
    expected = "&expected"; observed = "&kprx_inv_status"; abs_diff = .;
    result = ifc(expected = observed, 'PASS', 'FAIL');
  run;
  proc append base=work._va_gate data=work._va_g force; run;
%mend _va_gate;
%_va_gate(4, PASS)
%_va_gate(8, FAIL)
%_va_gate(11, FAIL)

/*----------------------------------------------------------------------------
  Results
----------------------------------------------------------------------------*/
data kprx.validation_analysis;
  length run_datetime $20 code_source $200;
  set work._va_r_status work._va_r_cat work._va_r_drug work._va_r_tie work._va_r_exc
      work._va_r_canon work._va_gate;
  run_datetime = put(datetime(), datetime20.);
  code_source = symget('kprx_src');
run;

proc sql noprint;
  select ifc(sum(result ne 'PASS') = 0, 'PASS', 'FAIL') into :kprx_validate_status trimmed
  from kprx.validation_analysis;
quit;

title1 "validate_analysis.sas: overall &kprx_validate_status";
proc sql;
  select test_group, count(*) as n_tests, sum(result = 'PASS') as n_pass,
         sum(result ne 'PASS') as n_fail
  from kprx.validation_analysis group by test_group;
quit;
title2 'Failed tests (none expected)';
proc print data=kprx.validation_analysis noobs; where result ne 'PASS';
  var test_id expected observed abs_diff;
run;
title;

proc datasets lib=work nolist nowarn; delete _va_: fx: ct12_: cn_: cv_: var_: pvm_: contrib_: inv_:; quit;
%put NOTE: KPRX: validate_analysis finished. Status=&kprx_validate_status;
