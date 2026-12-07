{{
  config({    
    "materialized": "ephemeral",
    "database": "qa_team",
    "schema": "qa_database"
  })
}}

WITH monthly_targets_csv AS (

  SELECT *
  
  FROM {{ prophecy_tmp_source('datagpt_complex_test_bundle', 'monthly_targets_csv') }}

),

orders_enriched AS (

  SELECT *
  
  FROM {{ ref('datagpt_complex_test_bundle__orders_enriched')}}

),

ta_actuals_by_country_month AS (

  SELECT 
    country,
    order_month,
    COUNT(*) AS total_orders,
    SUM(CASE
      WHEN is_revenue_recognized
        THEN 1
      ELSE 0
    END) AS completed_orders,
    SUM(CASE
      WHEN is_revenue_recognized
        THEN net_amount
      ELSE 0
    END) AS completed_net_sales,
    SUM(CASE
      WHEN is_revenue_recognized
        THEN gross_margin
      ELSE 0
    END) AS completed_gross_margin,
    SUM(CASE
      WHEN status = 'Refunded'
        THEN net_amount
      ELSE 0
    END) AS refunded_net_amount
  
  FROM orders_enriched AS ta_orders_enriched
  
  GROUP BY 
    country, order_month

),

ta_targets_vs_actuals AS (

  SELECT 
    COALESCE(t.country, a.country) AS country,
    COALESCE(t.month, a.order_month) AS month,
    t.sales_target,
    COALESCE(a.total_orders, 0) AS total_orders,
    COALESCE(a.completed_orders, 0) AS completed_orders,
    ROUND(COALESCE(a.completed_net_sales, 0), 2) AS completed_net_sales,
    ROUND(COALESCE(a.completed_gross_margin, 0), 2) AS completed_gross_margin,
    ROUND(COALESCE(a.refunded_net_amount, 0), 2) AS refunded_net_amount,
    ROUND(COALESCE(a.completed_net_sales, 0) - t.sales_target, 2) AS variance_to_target,
    ROUND(COALESCE(a.completed_net_sales, 0) / NULLIF(t.sales_target, 0) * 100, 1) AS target_attainment_pct,
    CASE
      WHEN t.country IS NULL
        THEN 'Actuals without target'
      WHEN a.country IS NULL
        THEN 'Target without actuals'
      ELSE 'Matched'
    END AS match_status
  
  FROM monthly_targets_csv AS t
  FULL JOIN ta_actuals_by_country_month AS a
     ON t.country = a.country AND t.month = a.order_month

),

target_attainment AS (

  SELECT * 
  
  FROM ta_targets_vs_actuals
  
  ORDER BY month ASC, country ASC

)

SELECT *

FROM target_attainment
