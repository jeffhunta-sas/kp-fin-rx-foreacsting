/* GLP-1 budget versus actual by month, 2026 (tested reference version)
   Purpose : Reference for Scene 1 Prompt 3. Copilot drafts its own code for
             this question; the presenter compares it with this version.
             Charts monthly GLP-1 budget and actual spending, adds up the
             year-to-date difference, and checks November against the
             approved Scene 1 program's result.
   Inputs  : KPRX.RX_DRUG_MONTH  (drug-level budget and actual rows)
             KPRX.VAR_CATEGORY   (category results from the approved program;
                                  run rx_budget_variance.sas first)
   Outputs : WORK.GLP1_MONTHLY, a chart, a monthly table, a November check
   Tested  : 2026-12-18. November difference $3,416,439.29 = MATCH;
             year-to-date difference $23,600,424. */

%let category = GLP1;
%let first_month = 2026-01;
%let last_month = 2026-11;

libname kprx "%sysget(HOME)/kp_rx_demo/data" access=readonly;

/* Step 1: monthly budget and actual totals for the category */
proc sql;
  create table work.glp1_monthly as
  select month,
         month_key,
         sum(case when scenario = 'budget' then spend else 0 end) as budget,
         sum(case when scenario = 'actual' then spend else 0 end) as actual
  from kprx.rx_drug_month
  where category_code = "&category"
    and month_key between "&first_month" and "&last_month"
  group by month, month_key
  order by month;
quit;

/* Step 2: monthly difference and running year-to-date difference */
data work.glp1_monthly;
  set work.glp1_monthly;
  difference = actual - budget;
  pct_difference = difference / budget;
  ytd_difference + difference;
  format month monyy7. budget actual difference ytd_difference dollar16.
         pct_difference percent8.1;
  label month = 'Month' budget = 'Budget' actual = 'Actual'
        difference = 'Actual minus budget' pct_difference = 'Percent over budget'
        ytd_difference = 'Year-to-date difference';
run;

/* Step 3: chart budget versus actual by month */
title "GLP-1 spending: budget versus actual, 2026";
proc sgplot data=work.glp1_monthly;
  series x=month y=budget / markers lineattrs=(thickness=2) legendlabel='Budget';
  series x=month y=actual / markers lineattrs=(thickness=2) legendlabel='Actual';
  xaxis label='Month' type=discrete valuesformat=monname3.;
  yaxis label='Spending' valuesformat=dollar16.;
run;

/* Step 4: monthly table with the year-to-date difference */
title "GLP-1 monthly difference and year-to-date total";
proc print data=work.glp1_monthly noobs label;
  var month budget actual difference pct_difference ytd_difference;
  sum budget actual difference;
run;

/* Step 5: check November against the approved program's result */
title "Check: November difference versus the approved program";
proc sql;
  select month_key label='Month',
         difference format=dollar16.2 label='This query',
         (select dollar_variance from kprx.var_category
           where category_code = "&category") format=dollar16.2 label='Approved program',
         case when abs(difference - (select dollar_variance from kprx.var_category
                                      where category_code = "&category")) <= 0.005
              then 'MATCH' else 'DIFFERENT' end label='Result'
  from work.glp1_monthly
  where month_key = "&last_month";
quit;
title;
