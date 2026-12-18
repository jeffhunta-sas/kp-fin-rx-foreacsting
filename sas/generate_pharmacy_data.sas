/*============================================================================
  Program : generate_pharmacy_data.sas
  Purpose : Generate the single canonical SYNTHETIC outpatient pharmacy
            scenario used by all three demo scenes:
              - drug-level monthly ACTUAL rows (60 months)
              - drug-level monthly synthetic BUDGET rows (calendar 2026)
              - monthly membership and composition (candidate predictors)
              - monthly actual-spend history for forecasting (Scene 3),
                summed from the same drug-level actual rows as Scene 1
  Inputs  : None. Every value is generated here with fixed seeds.
  Outputs : &kprx_gen_outlib..RX_CATEGORY      category assumptions
            &kprx_gen_outlib..RX_DRUG_MASTER   synthetic drug hierarchy
            &kprx_gen_outlib..RX_MEMBER_MONTH  membership and shares
            &kprx_gen_outlib..RX_DRUG_MONTH    drug x month x scenario
            &kprx_gen_outlib..RX_MONTHLY_HISTORY  Scene 3 target+inputs
            &kprx_gen_outlib..RX_GEN_DIGEST    row counts, totals, MD5
  Usage   : %let kprx_gen_outlib=kprx;  (default)  then include this file.
            validate_demo_data.sas re-runs it into WORK to prove that
            repeated runs give identical results.
  Notes   : GPI-10, GPI-14 and NDC values are invented. GPI codes start
            with "00" and NDCs with labeler "00000", which are not
            assigned to real products. Drug labels start with "Syn".
            Dollar amounts are synthetic and are not KP results.
            1.1.x: two GLP-1 GPI-14s are split into two NDC packages
            (section 6). The split uses no random draws, so every total
            and every other product's rows are the same as in 1.0.0.
            The Scene 3 target is summed from the pre-split rows, so it
            is bit-for-bit the 1.0.0 target (section 8).
============================================================================*/

%global kprx_gen_outlib kprx_seed kprx_version kprx_hist_start kprx_n_months
        kprx_budget_year;
%if %length(&kprx_gen_outlib) = 0 %then %do; %let kprx_gen_outlib = kprx; %end;
%let kprx_version     = KPRX-SYN-1.1.1;
%let kprx_seed        = 20261217;
%let kprx_hist_start  = 01DEC2021;   /* first history month                */
%let kprx_n_months    = 60;          /* Dec 2021 - Nov 2026                */
%let kprx_budget_year = 2026;        /* budget months Jan - Dec 2026       */

/*----------------------------------------------------------------------------
  1. Category assumptions
     beta_age65    : utilization sensitivity to the 65+ member share
     beta_medicaid : utilization sensitivity to the Medicaid member share
     bud_util_growth / bud_price_incr : budget planning assumptions
       (budget quantity = same month of 2025 x (1 + bud_util_growth);
        budget price    = Dec 2025 actual unit price x (1 + bud_price_incr))
----------------------------------------------------------------------------*/
data &kprx_gen_outlib..rx_category;
  infile datalines dlm='|' dsd truncover;
  length category_code $5 category $40;
  input category_id category_code $ category $ beta_age65 beta_medicaid
        bud_util_growth bud_price_incr;
  label category_id     = 'Category sort order'
        category_code   = 'Category code'
        category        = 'Therapeutic category (synthetic grouping)'
        beta_age65      = 'Generator: utilization sensitivity to 65+ share'
        beta_medicaid   = 'Generator: utilization sensitivity to Medicaid share'
        bud_util_growth = 'Budget assumption: utilization growth vs same month 2025'
        bud_price_incr  = 'Budget assumption: unit price increase vs Dec 2025';
datalines;
1|GLP1|Diabetes - GLP-1 Agonists|0.3|0|0.15|0.04
2|INSUL|Diabetes - Insulins|0.6|0|0.01|0.02
3|ONCO|Oncology - Oral Agents|0.7|0|0.06|0.06
4|IMMU|Immunology - Specialty Biologics|0.1|0|0.04|0.05
5|CARD|Cardiovascular|0.8|0|0.02|0
6|RESP|Respiratory - Inhalers|0.3|0.2|0.01|0.03
7|BEHV|Behavioral Health|-0.2|0.4|0.03|0.02
;
run;

/*----------------------------------------------------------------------------
  2. Synthetic drug hierarchy and generator parameters
     base_qty   : 30-day-equivalent fills per month at the Dec 2021
                  membership level (or at launch for new products)
     base_price : paid amount per 30-day fill in Dec 2021 (or launch year)
     price_incr : list price step applied each January
     util_growth: underlying annual utilization trend
     season_amp : winter seasonal amplitude (peak in January)
     launch_ym / exit_ym : first / last month with dispensing
     zero_ym    : month with a recorded row but zero dispensing (shortage)
     event      : named scenario event, documented in KP_RX_DATA_DICTIONARY.md
----------------------------------------------------------------------------*/
data work._kprx_drug_spec;
  infile datalines dlm='|' dsd truncover;
  length category_code $5 drug_label $40 launch_ym exit_ym zero_ym $7 event $12;
  input category_id drug_no strength_no pkg_no product_no category_code $
        drug_label $ base_qty base_price price_incr util_growth season_amp
        launch_ym $ exit_ym $ zero_ym $ event $;
datalines;
1|1|10|1|1101|GLP1|Syn GLP-1 Agent A pen|2600|850|0.045|0.18|0||||ACCEL
1|2|10|1|1201|GLP1|Syn GLP-1 Agent B pen|1800|920|0.05|0.22|0||||PRICE_JUL26
1|3|20|1|1301|GLP1|Syn GLP-1 Agent C oral|700|980|0.05|0.10|0||||
1|4|10|1|1401|GLP1|Syn GLP-1 Agent D daily|900|760|0.03|-0.08|0||||
1|5|10|1|1501|GLP1|Syn GLP-1 Agent E pen|400|1150|0|0|0|2026-07|||RAMP6
2|1|10|1|2101|INSUL|Syn Basal Insulin A|3200|320|0|0.01|0||||PRICE_CUT26
2|2|10|1|2201|INSUL|Syn Basal Insulin B|1500|290|0.02|0.01|0||||
2|3|10|1|2301|INSUL|Syn Rapid Insulin A|2100|260|0.02|0.01|0||||
2|4|10|1|2401|INSUL|Syn Rapid Insulin B|900|240|0.02|0|0||||
3|1|10|1|3101|ONCO|Syn Oral Oncology Agent A|110|13500|0.06|0.06|0||||
3|2|10|1|3201|ONCO|Syn Oral Oncology Agent B|75|15800|0.06|0.08|0||||
3|3|10|1|3301|ONCO|Syn Oral Oncology Agent C|60|11200|0.05|0.02|0||2026-08||
3|4|10|1|3401|ONCO|Syn Oral Oncology Agent D|40|9800|0.05|0.04|0|||2026-11|
4|1|10|1|4101|IMMU|Syn Immunology Biologic A pen|250|6900|0.05|0.03|0||||BIOSIM_LOSS
4|1|10|2|4102|IMMU|Syn Immunology Biologic A syringe|170|6900|0.05|0.03|0||||BIOSIM_LOSS
4|2|10|1|4201|IMMU|Syn Immunology Biosimilar A1|260|2600|0|0|0|2025-03|||RAMP18
4|3|10|1|4301|IMMU|Syn Immunology Biologic B|310|7400|0.055|0.05|0||||
4|4|10|1|4401|IMMU|Syn Immunology Biologic C|150|5600|0.04|0.02|0||||
5|1|10|1|5101|CARD|Syn Statin generic|21000|12|-0.03|0.02|0||||
5|2|10|1|5201|CARD|Syn ARB generic|15000|14|-0.02|0.01|0||||
5|3|10|1|5301|CARD|Syn Anticoagulant A|3800|540|0.06|0.04|0||||
5|4|10|1|5401|CARD|Syn Anticoagulant B|2200|560|0.06|0.03|0||||
5|5|10|1|5501|CARD|Syn PCSK9 Inhibitor|260|520|0|0.10|0||||
6|1|10|1|6101|RESP|Syn ICS-LABA Inhaler A|4200|310|0.03|0.01|0.15||||
6|2|10|1|6201|RESP|Syn ICS-LABA Inhaler B|2300|290|0.03|0|0.15||||
6|3|10|1|6301|RESP|Syn Rescue Inhaler|6000|45|0.02|0.01|0.25||||
6|4|10|1|6401|RESP|Syn LAMA Inhaler|1500|420|0.03|0.02|0.10||||
7|1|10|1|7101|BEHV|Syn SSRI generic|24000|9|-0.02|0.03|0.03||||
7|2|10|1|7201|BEHV|Syn SNRI generic|9000|15|-0.01|0.03|0.03||||
7|3|10|1|7301|BEHV|Syn LAI Antipsychotic|380|2400|0.04|0.04|0||||
7|4|10|1|7401|BEHV|Syn ADHD Stimulant|7000|95|0.03|0.05|0.05||||
;
run;

proc sql;
  create table work._kprx_spec as
  select d.*, c.category, c.beta_age65, c.beta_medicaid,
         c.bud_util_growth, c.bud_price_incr
  from work._kprx_drug_spec as d
       inner join &kprx_gen_outlib..rx_category as c
       on d.category_code = c.category_code
  order by d.product_no;
quit;

data &kprx_gen_outlib..rx_drug_master;
  set work._kprx_spec;
  length gpi10 $10 gpi14 $14 ndc $11 unit $6;
  gpi10 = cats('00', put(category_id, z2.), '01', put(drug_no, z4.));
  gpi14 = cats(gpi10, put(strength_no, z4.));
  ndc   = cats('00000', put(product_no, z4.), put(pkg_no, z2.));
  unit  = 'RX30';
  label gpi10 = 'Synthetic GPI-10 (drug group)'
        gpi14 = 'Synthetic GPI-14 (drug + strength)'
        ndc   = 'Synthetic 11-digit NDC'
        unit  = 'Dispensing unit: 30-day-equivalent fill';
  keep category_id category_code category gpi10 gpi14 ndc product_no drug_label
       unit base_qty base_price price_incr util_growth season_amp launch_ym
       exit_ym zero_ym event beta_age65 beta_medicaid;
run;

/*----------------------------------------------------------------------------
  3. Membership and composition (candidate forecasting predictors)
     Segment counts are generated, then shares are derived from them.
     Gender has NO effect on utilization in this generator (see dictionary).
----------------------------------------------------------------------------*/
data &kprx_gen_outlib..rx_member_month;
  call streaminit(&kprx_seed);
  length month_key $7;
  format month yymmd7.;
  array raw{4}  _temporary_;
  array ag_c{4} _temporary_ (0.24 0.44 0.30 0.02);   /* commercial age mix */
  array ag_m{4} _temporary_ (0.00 0.02 0.06 0.92);   /* medicare           */
  array ag_d{4} _temporary_ (0.42 0.38 0.17 0.03);   /* medicaid           */
  array ag_x{4} _temporary_ (0.10 0.42 0.44 0.04);   /* exchange           */
  unwind_start = '01APR2023'd;
  unwind_end   = '01JUN2024'd;
  do month_index = 1 to &kprx_n_months;
    month     = intnx('month', "&kprx_hist_start"d, month_index - 1, 'b');
    month_key = put(month, yymmd7.);
    yrs       = (month_index - 1) / 12;
    n_jan     = year(month) - 2021;

    z1 = rand('normal'); z2 = rand('normal'); z3 = rand('normal'); z4 = rand('normal');
    members_commercial = round(400000 * 1.008**yrs * 1.005**n_jan * (1 + 0.002*z1));
    members_medicare   = round(140000 * 1.035**yrs * (1 + 0.002*z2));
    if month < unwind_start then mcd = 85000 * 1.005**yrs;
    else if month <= unwind_end then do;
      frac = intck('month', unwind_start, month) / intck('month', unwind_start, unwind_end);
      mcd  = 85000 * 1.005**yrs * (1 - frac) + 66000 * frac;
    end;
    else mcd = 66000 * 1.005**(intck('month', unwind_end, month) / 12);
    members_medicaid   = round(mcd * (1 + 0.003*z3));
    members_exchange   = round(25000 * 1.06**n_jan * (1 + 0.004*z4));
    members = members_commercial + members_medicare + members_medicaid + members_exchange;

    share_lob_commercial = members_commercial / members;
    share_lob_medicare   = members_medicare   / members;
    share_lob_medicaid   = members_medicaid   / members;
    share_lob_exchange   = members_exchange   / members;

    tot = 0;
    do k = 1 to 4;
      raw{k} = (ag_c{k}*members_commercial + ag_m{k}*members_medicare
              + ag_d{k}*members_medicaid   + ag_x{k}*members_exchange) / members
              * (1 + 0.002*rand('normal'));
      tot = tot + raw{k};
    end;
    share_age_0_17  = raw{1} / tot;
    share_age_18_44 = raw{2} / tot;
    share_age_45_64 = raw{3} / tot;
    share_age_65p   = raw{4} / tot;

    share_female = (0.505*members_commercial + 0.545*members_medicare
                  + 0.560*members_medicaid   + 0.520*members_exchange) / members
                  + 0.0007*rand('normal');
    share_male   = 1 - share_female;
    output;
  end;
  label month_index = 'Month sequence (1 = Dec 2021)'
        members     = 'Total enrolled members (synthetic)';
  keep month_index month month_key members members_: share_:;
run;

/*----------------------------------------------------------------------------
  4. Drug-level monthly ACTUAL rows
----------------------------------------------------------------------------*/
data work._kprx_actual;
  length members share_age_65p share_lob_medicaid 8;
  if _n_ = 1 then do;
    call streaminit(%eval(&kprx_seed + 1));
    declare hash mm(dataset: "&kprx_gen_outlib..rx_member_month");
    mm.defineKey('month_index');
    mm.defineData('members', 'share_age_65p', 'share_lob_medicaid');
    mm.defineDone();
    month_index = 1;
    rc = mm.find();
    base_members = members; base_65 = share_age_65p; base_mcd = share_lob_medicaid;
    retain base_members base_65 base_mcd;
  end;
  set &kprx_gen_outlib..rx_drug_master;
  length scenario $8 month_key $7;
  format month yymmd7.;
  call missing(members, share_age_65p, share_lob_medicaid);
  pi = constant('pi');
  launch_dt = .; exit_dt = .; zero_dt = .;
  if launch_ym ne '' then launch_dt = input(cats(launch_ym, '-01'), yymmdd10.);
  if exit_ym   ne '' then exit_dt   = input(cats(exit_ym,   '-01'), yymmdd10.);
  if zero_ym   ne '' then zero_dt   = input(cats(zero_ym,   '-01'), yymmdd10.);
  sigma = 0.02 + 0.6 / sqrt(base_qty);
  scenario = 'actual';

  do month_index = 1 to &kprx_n_months;
    z_qty   = rand('normal');                 /* drawn every month for stable streams */
    z_price = rand('normal');
    month     = intnx('month', "&kprx_hist_start"d, month_index - 1, 'b');
    month_key = put(month, yymmd7.);
    if (launch_dt = . or month >= launch_dt) and (exit_dt = . or month <= exit_dt) then do;
      rc = mm.find();
      k_launch = ifn(launch_dt = ., month_index - 1, intck('month', launch_dt, month));
      days_fac = day(intnx('month', month, 0, 'e')) / 30.4375;
      season   = 1 + season_amp * cos(2 * pi * (month(month) - 1) / 12);
      trend    = (1 + util_growth) ** (k_launch / 12);
      memfac   = members / base_members;
      agefac   = 1 + beta_age65    * (share_age_65p / base_65 - 1);
      mcdfac   = 1 + beta_medicaid * (share_lob_medicaid / base_mcd - 1);
      evt = 1;
      if event = 'ACCEL' and month >= '01JAN2026'd then
        evt = 1.025 ** intck('month', '01DEC2025'd, month);
      else if event = 'RAMP6'  then evt = min(1, (k_launch + 1) / 6);
      else if event = 'RAMP18' then evt = min(1, (k_launch + 1) / 18);
      else if event = 'BIOSIM_LOSS' and month >= '01MAR2025'd then
        evt = 1 - 0.45 * min(1, (intck('month', '01MAR2025'd, month) + 1) / 18);

      quantity = round(base_qty * days_fac * season * trend * memfac * agefac
                       * mcdfac * evt * exp(sigma * z_qty));
      if zero_dt ne . and month = zero_dt then quantity = 0;

      n_incr = year(month) - ifn(launch_dt = ., 2021, year(launch_dt));
      price  = base_price * (1 + price_incr) ** n_incr;
      if event = 'PRICE_CUT26' and month >= '01JAN2026'd then price = price * 0.70;
      if event = 'PRICE_JUL26' and month >= '01JUL2026'd then price = price * 1.06;
      price  = price * exp(0.004 * z_price);

      spend = round(quantity * price, 0.01);
      if quantity > 0 then unit_price = spend / quantity;
      else unit_price = .;
      output;
    end;
  end;
  keep scenario month month_key category_id category_code category gpi10 gpi14
       ndc product_no drug_label unit quantity spend unit_price;
run;

/*----------------------------------------------------------------------------
  5. Drug-level synthetic BUDGET rows for &kprx_budget_year
     Built only from information available at Dec 2025 (budget time):
       - drugs dispensed in Dec 2025 are budgeted for every 2026 month
       - quantity: same month of 2025 (or Dec 2025 if no 2025 row) x (1+growth)
       - price   : Dec 2025 actual unit price x (1+planned increase)
     Products launched after Dec 2025 are not in the budget (entrants);
     products that exit in 2026 remain in the budget (exits).
----------------------------------------------------------------------------*/
proc sql;
  create table work._kprx_bud_drugs as
  select a.category_id, a.category_code, a.category, a.gpi10, a.gpi14, a.ndc,
         a.product_no, a.drug_label, a.unit,
         a.quantity as q_dec25, a.unit_price as p_dec25,
         c.bud_util_growth, c.bud_price_incr
  from work._kprx_actual as a
       inner join &kprx_gen_outlib..rx_category as c
       on a.category_code = c.category_code
  where a.month = '01DEC2025'd and a.quantity > 0;

  create table work._kprx_bud_months as
  select distinct month, month_key from work._kprx_actual
  where year(month) = %eval(&kprx_budget_year - 1);

  create table work._kprx_budget_pre as
  select d.*, intnx('month', m.month, 12, 'b') as month format=yymmd7.,
         p.quantity as q_prior
  from work._kprx_bud_drugs as d
       cross join work._kprx_bud_months as m
       left join work._kprx_actual as p
       on p.ndc = d.ndc and p.month = m.month and p.quantity > 0;
quit;

data work._kprx_budget;
  set work._kprx_budget_pre;
  length scenario $8 month_key $7;
  scenario  = 'budget';
  month_key = put(month, yymmd7.);
  quantity  = round(coalesce(q_prior, q_dec25) * (1 + bud_util_growth));
  spend     = round(quantity * p_dec25 * (1 + bud_price_incr), 0.01);
  if quantity > 0 then unit_price = spend / quantity;
  else unit_price = .;
  keep scenario month month_key category_id category_code category gpi10 gpi14
       ndc product_no drug_label unit quantity spend unit_price;
run;

/*----------------------------------------------------------------------------
  6. Package splits: some GPI-14s are sold as two NDC packages
     The parent NDC's quantity and spend are split between the parent NDC
     and a second package NDC with a fixed share (no random draws), so drug,
     GPI-14, category and monthly totals, and every other product's rows,
     are unchanged. Both packages carry the parent's price per 30-day fill.
       pkg_share_start : second package's share of fills up to Dec 2025
       pkg_share_step  : added to that share each month from Jan 2026
                         (actual rows only; capped at 0.9)
     The budget uses the Dec 2025 share for every 2026 month (no hindsight),
     so a share shift in 2026 shows up as NDC-level mix inside the GPI-14.
     The package's RX_DRUG_MASTER row copies the parent's generator
     parameters; only NDC and label differ.
----------------------------------------------------------------------------*/
data work._kprx_pkg_spec;
  infile datalines dlm='|' dsd truncover;
  length parent_ndc new_ndc $11 new_label $40;
  input parent_ndc $ new_ndc $ new_label $ pkg_share_start pkg_share_step;
datalines;
00000110101|00000110102|Syn GLP-1 Agent A pen 3-pen carton|0.30|0.025
00000120101|00000120102|Syn GLP-1 Agent B pen 3-pen carton|0.35|0
;
run;

/*--- Canonical drug x month x scenario rows, with package splits applied */
data work._kprx_dm;
  length scenario $8 source_version $16;
  if _n_ = 1 then do;
    if 0 then set work._kprx_pkg_spec;
    declare hash pk(dataset: 'work._kprx_pkg_spec');
    pk.defineKey('parent_ndc');
    pk.defineData('new_ndc', 'new_label', 'pkg_share_start', 'pkg_share_step');
    pk.defineDone();
  end;
  set work._kprx_actual work._kprx_budget;
  source_version = "&kprx_version";
  parent_ndc = ndc;
  if pk.find() ne 0 then output;
  else do;
    if scenario = 'budget' then pkg_share = pkg_share_start;
    else pkg_share = min(0.9, pkg_share_start
                     + pkg_share_step * max(0, intck('month', '01DEC2025'd, month)));
    q_all = quantity;
    s_all = spend;
    q_new = round(q_all * pkg_share);
    if q_all > 0 then s_new = round(s_all * q_new / q_all, 0.01);
    else s_new = 0;
    /* parent package keeps the remainder */
    quantity = q_all - q_new;
    spend    = round(s_all - s_new, 0.01);
    if quantity > 0 then unit_price = spend / quantity;
    else unit_price = .;
    output;
    /* second package */
    ndc        = new_ndc;
    drug_label = new_label;
    quantity   = q_new;
    spend      = s_new;
    if quantity > 0 then unit_price = spend / quantity;
    else unit_price = .;
    output;
  end;
  drop parent_ndc new_ndc new_label pkg_share_start pkg_share_step pkg_share
       q_all s_all q_new s_new;
run;

/*--- Add the package NDCs to the drug master (after all random draws) */
proc sql;
  create table work._kprx_pkg_master as
  select m.*, s.new_ndc, s.new_label
  from &kprx_gen_outlib..rx_drug_master as m
       inner join work._kprx_pkg_spec as s
       on m.ndc = s.parent_ndc;
quit;

data work._kprx_pkg_master;
  set work._kprx_pkg_master;
  ndc        = new_ndc;
  drug_label = new_label;
  drop new_ndc new_label;
run;

data &kprx_gen_outlib..rx_drug_master;
  set &kprx_gen_outlib..rx_drug_master work._kprx_pkg_master;
run;

proc sort data=&kprx_gen_outlib..rx_drug_master;
  by product_no ndc;
run;

/*----------------------------------------------------------------------------
  7. Canonical drug x month x scenario table
----------------------------------------------------------------------------*/

proc sort data=work._kprx_dm
          out=&kprx_gen_outlib..rx_drug_month(drop=product_no category_id);
  by scenario month category_code ndc;
run;

data &kprx_gen_outlib..rx_drug_month;
  retain scenario month month_key category_code category gpi10 gpi14 ndc
         drug_label unit quantity spend unit_price source_version;
  set &kprx_gen_outlib..rx_drug_month;
  format spend dollar18.2 unit_price dollar14.4 quantity comma12.;
  label scenario   = 'Scenario: actual or budget (synthetic drug-level budget)'
        month      = 'Month (first day)'
        month_key  = 'Month as YYYY-MM'
        quantity   = 'Dispensed quantity (30-day-equivalent fills)'
        spend      = 'Spend in USD (synthetic, rounded to cents)'
        unit_price = 'Derived unit price = spend / quantity (missing if quantity = 0)'
        source_version = 'Generator version';
run;

/*----------------------------------------------------------------------------
  8. Scene 3 monthly history: target summed from the actual drug rows
     The target is summed from the rows BEFORE the package split (section 6),
     in the same row order as 1.0.0, so it is bit-for-bit the 1.0.0 target.
     Summing the split rows gives the same total to the cent, but a
     different floating-point sum (about 1e-9), and that was enough to
     change Scene 3's automatic input selection at origin 48 (tested
     2026-12-18). validate_demo_data.sas still checks, every month, that
     this target equals the sum of the RX_DRUG_MONTH actual rows (0.005).
     n_drug_rows counts the RX_DRUG_MONTH rows (after the split).
----------------------------------------------------------------------------*/
data work._kprx_presplit;
  set work._kprx_actual work._kprx_budget;
run;

proc sort data=work._kprx_presplit;
  by scenario month category_code ndc;
run;

proc sql;
  create table work._kprx_hist_sum as
  select month, sum(spend) as actual_spend, sum(quantity) as actual_quantity
  from work._kprx_presplit
  where scenario = 'actual'
  group by month;

  create table work._kprx_hist as
  select s.month, s.actual_spend, n.n_drug_rows, s.actual_quantity
  from work._kprx_hist_sum as s
       inner join (select month, count(*) as n_drug_rows
                   from &kprx_gen_outlib..rx_drug_month
                   where scenario = 'actual' group by month) as n
       on s.month = n.month
  order by s.month;
quit;

data &kprx_gen_outlib..rx_monthly_history;
  merge work._kprx_hist(in=h) &kprx_gen_outlib..rx_member_month(in=m);
  by month;
  if not (h and m) then put 'ERROR: KPRX: history and membership months do not align ' month=;
  length source_version $16;
  source_version = "&kprx_version";
  format actual_spend dollar18.2 members comma12.;
  label actual_spend = 'Actual outpatient pharmacy spend, USD (sum of drug rows)'
        share_lob_medicare = 'LOB share: Medicare (reference = Commercial)'
        share_lob_medicaid = 'LOB share: Medicaid (reference = Commercial)'
        share_lob_exchange = 'LOB share: Exchange (reference = Commercial)'
        share_age_0_17  = 'Age share 0-17 (reference = 18-44)'
        share_age_45_64 = 'Age share 45-64 (reference = 18-44)'
        share_age_65p   = 'Age share 65+ (reference = 18-44)'
        share_female    = 'Gender share female (reference = male)';
  keep month month_key month_index actual_spend actual_quantity n_drug_rows members
       share_lob_medicare share_lob_medicaid share_lob_exchange
       share_age_0_17 share_age_45_64 share_age_65p share_female source_version;
run;

/*----------------------------------------------------------------------------
  9. Reproducibility digest: row counts, totals and an MD5 chain over every
     row of each output table (sorted by its key)
----------------------------------------------------------------------------*/
%macro _kprx_digest(tbl, keys, vars);
  proc sort data=&kprx_gen_outlib..&tbl out=work._kprx_dg; by &keys; run;
  data work._kprx_dg_&tbl(keep=table_name n_rows sum_check md5_digest);
    length table_name $32 md5_digest $32 rowtxt $2000;
    retain md5_digest '' n_rows 0 sum_check 0;
    set work._kprx_dg end=eof;
    rowtxt = catx('|', of &vars);
    md5_digest = put(md5(cats(md5_digest, '|', rowtxt)), $hex32.);
    n_rows + 1;
    array nn{*} _numeric_;
    do _i = 1 to dim(nn);
      if vname(nn{_i}) not in ('n_rows', 'sum_check', '_i') then
        sum_check + round(coalesce(nn{_i}, 0), 1e-6);
    end;
    table_name = "&tbl";
    if eof then output;
  run;
%mend _kprx_digest;

%_kprx_digest(rx_drug_month, scenario month ndc,
  scenario month_key ndc gpi14 category_code quantity spend)
%_kprx_digest(rx_member_month, month_index,
  month_key members share_lob_medicare share_age_65p share_female)
%_kprx_digest(rx_monthly_history, month_index,
  month_key actual_spend members share_lob_medicaid share_age_0_17)

data &kprx_gen_outlib..rx_gen_digest;
  length source_version $16;
  set work._kprx_dg_rx_drug_month work._kprx_dg_rx_member_month
      work._kprx_dg_rx_monthly_history;
  source_version = "&kprx_version";
  format sum_check 24.6;
run;

proc datasets lib=work nolist;
  delete _kprx_:;
quit;

%put NOTE: KPRX: generator &kprx_version finished into library &kprx_gen_outlib..;
