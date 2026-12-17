/*============================================================================
  Scene 1, OPTIONAL - reference version of the simple exploratory query
  Purpose : What a reviewed, Copilot-drafted "simple category summary"
            should look like. It reads the canonical table directly and
            does NOT use or change the validated decomposition.
  Check   : Its category totals must equal KPRX.VAR_CATEGORY from the
            validated routine (the second query shows the difference).
  Send with : SAS MCP tool execute_sas_code, only after reviewing the code.
============================================================================*/
libname kprx "%sysget(HOME)/kp_rx_demo/data" access=readonly;

proc sql;
  title 'Exploratory: November 2026 spend by category, budget vs actual (synthetic)';
  create table work.explore_cat as
  select category_code,
         sum(case when scenario = 'budget' then spend else 0 end) as budget_spend format=dollar16.2,
         sum(case when scenario = 'actual' then spend else 0 end) as actual_spend format=dollar16.2,
         calculated actual_spend - calculated budget_spend as difference format=dollar16.2
  from kprx.rx_drug_month
  where month_key = '2026-11'
  group by category_code
  order by calculated difference desc;
  select * from work.explore_cat;

  title 'Cross-check against the validated variance routine (expect 0.00 everywhere)';
  select e.category_code, e.difference format=dollar16.2,
         v.dollar_variance format=dollar16.2,
         abs(e.difference - v.dollar_variance) as abs_gap format=12.6
  from work.explore_cat as e inner join kprx.var_category as v
       on e.category_code = v.category_code;
quit;
title;
