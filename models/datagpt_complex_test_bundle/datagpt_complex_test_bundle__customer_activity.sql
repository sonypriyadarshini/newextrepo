{{
  config({    
    "materialized": "ephemeral",
    "database": "qa_team",
    "schema": "qa_database"
  })
}}

WITH orders_enriched AS (

  SELECT *
  
  FROM {{ ref('datagpt_complex_test_bundle__orders_enriched')}}

),

customer_events_json AS (

  SELECT *
  
  FROM {{ prophecy_tmp_source('datagpt_complex_test_bundle', 'customer_events_json') }}

),

ca_events_flat AS (

  SELECT 
    event_id,
    customer.id AS customer_id,
    customer.country AS event_country,
    event_type,
    metadata.channel AS event_channel,
    metadata.device AS event_device,
    metadata.attributes.campaign AS campaign,
    metadata.attributes.score AS engagement_score
  
  FROM customer_events_json

),

ca_orders_with_customer AS (

  SELECT * 
  
  FROM orders_enriched AS ca_orders_enriched
  
  WHERE customer_id IS NOT NULL

),

ca_orders_by_customer AS (

  SELECT 
    customer_id,
    MAX(customer_segment) AS customer_segment,
    MAX(account_status) AS account_status,
    MAX(CASE
      WHEN is_customer_matched
        THEN 1
      ELSE 0
    END) = 1 AS is_in_customer_master,
    COUNT(*) AS total_orders,
    SUM(CASE
      WHEN is_revenue_recognized
        THEN 1
      ELSE 0
    END) AS completed_orders,
    ROUND(SUM(CASE
      WHEN is_revenue_recognized
        THEN net_amount
      ELSE 0
    END), 2) AS completed_net_sales,
    MAX(order_date) AS last_order_date
  
  FROM ca_orders_with_customer
  
  GROUP BY customer_id

),

ca_events_by_customer AS (

  SELECT 
    customer_id,
    COUNT(*) AS total_events,
    SUM(CASE
      WHEN event_type = 'purchase'
        THEN 1
      ELSE 0
    END) AS purchase_events,
    SUM(CASE
      WHEN event_type = 'login'
        THEN 1
      ELSE 0
    END) AS login_events,
    SUM(CASE
      WHEN event_type = 'support'
        THEN 1
      ELSE 0
    END) AS support_events,
    SUM(CASE
      WHEN event_type = 'refund'
        THEN 1
      ELSE 0
    END) AS refund_events,
    ROUND(AVG(engagement_score), 3) AS avg_engagement_score,
    COUNT(DISTINCT campaign) AS distinct_campaigns
  
  FROM ca_events_flat
  
  GROUP BY customer_id

),

customer_activity AS (

  SELECT 
    COALESCE(o.customer_id, e.customer_id) AS customer_id,
    o.customer_segment,
    o.account_status,
    o.is_in_customer_master,
    COALESCE(o.total_orders, 0) AS total_orders,
    COALESCE(o.completed_orders, 0) AS completed_orders,
    COALESCE(o.completed_net_sales, 0) AS completed_net_sales,
    o.last_order_date,
    COALESCE(e.total_events, 0) AS total_events,
    COALESCE(e.purchase_events, 0) AS purchase_events,
    COALESCE(e.login_events, 0) AS login_events,
    COALESCE(e.support_events, 0) AS support_events,
    COALESCE(e.refund_events, 0) AS refund_events,
    e.avg_engagement_score,
    COALESCE(e.distinct_campaigns, 0) AS distinct_campaigns,
    CASE
      WHEN o.customer_id IS NULL
        THEN 'Events only'
      WHEN e.customer_id IS NULL
        THEN 'Orders only'
      ELSE 'Orders and events'
    END AS activity_coverage
  
  FROM ca_orders_by_customer AS o
  FULL JOIN ca_events_by_customer AS e
     ON o.customer_id = e.customer_id

)

SELECT *

FROM customer_activity
