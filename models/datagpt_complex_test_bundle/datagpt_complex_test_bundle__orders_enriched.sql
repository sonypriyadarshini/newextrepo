{{
  config({    
    "materialized": "ephemeral",
    "database": "qa_team",
    "schema": "qa_database"
  })
}}

WITH customers_csv AS (

  SELECT *
  
  FROM {{ prophecy_tmp_source('datagpt_complex_test_bundle', 'customers_csv') }}

),

orders_csv AS (

  SELECT *
  
  FROM {{ prophecy_tmp_source('datagpt_complex_test_bundle', 'orders_csv') }}

),

oe_orders_dup_count AS (

  SELECT 
    *,
    COUNT(*) OVER (PARTITION BY order_id) AS source_row_count
  
  FROM orders_csv

),

oe_orders_dedup AS (

  SELECT * 
  
  FROM oe_orders_dup_count
  
  QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_date) = 1

),

products_csv AS (

  SELECT *
  
  FROM {{ prophecy_tmp_source('datagpt_complex_test_bundle', 'products_csv') }}

),

order_customer_map_csv AS (

  SELECT *
  
  FROM {{ prophecy_tmp_source('datagpt_complex_test_bundle', 'order_customer_map_csv') }}

),

oe_map_dedup AS (

  SELECT DISTINCT *
  
  FROM order_customer_map_csv

),

oe_orders_joined AS (

  SELECT 
    o.order_id,
    CAST(o.order_date AS DATE) AS order_date,
    DATE_FORMAT(CAST(o.order_date AS DATE), 'yyyy-MM') AS order_month,
    o.country,
    o.channel,
    o.status,
    o.currency,
    o.product_id,
    p.product_name,
    p.category,
    p.segment AS product_segment,
    p.supplier_id,
    m.customer_id,
    c.customer_segment,
    c.account_status,
    o.quantity,
    o.unit_price,
    p.cost AS unit_cost,
    o.discount_pct AS discount_pct_raw,
    COALESCE(o.discount_pct, 0.0) AS discount_pct,
    o.source_row_count,
    p.product_id IS NOT NULL AS is_product_matched,
    m.customer_id IS NOT NULL AS is_order_mapped,
    c.customer_id IS NOT NULL AS is_customer_matched
  
  FROM oe_orders_dedup AS o
  LEFT JOIN products_csv AS p
     ON o.product_id = p.product_id
  LEFT JOIN oe_map_dedup AS m
     ON o.order_id = m.order_id
  LEFT JOIN customers_csv AS c
     ON m.customer_id = c.customer_id

),

orders_enriched AS (

  SELECT 
    order_id,
    order_date,
    order_month,
    country,
    channel,
    status,
    currency,
    product_id,
    product_name,
    category,
    product_segment,
    supplier_id,
    customer_id,
    customer_segment,
    account_status,
    quantity,
    unit_price,
    unit_cost,
    discount_pct,
    ROUND(quantity * unit_price, 2) AS gross_amount,
    ROUND(quantity * unit_price * (1 - discount_pct), 2) AS net_amount,
    ROUND(quantity * unit_price * (1 - discount_pct) - quantity * unit_cost, 2) AS gross_margin,
    status = 'Completed' AS is_revenue_recognized,
    discount_pct_raw IS NULL AS is_discount_missing,
    source_row_count > 1 AS is_duplicate_in_source,
    source_row_count - 1 AS duplicate_rows_removed,
    is_product_matched,
    is_order_mapped,
    is_customer_matched
  
  FROM oe_orders_joined

)

SELECT *

FROM orders_enriched
