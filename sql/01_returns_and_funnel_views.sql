-- =============================================================================
-- AuraRetail Returns & Anomaly Root-Cause Views
-- Extends `auraretail_ds` with:
--   1. v_return_anomaly_features     : Customer-level return, glitch, ticket & funnel features
--   2. v_category_region_return_matrix: Product category x region x channel return/glitch breakdown
-- =============================================================================

CREATE OR REPLACE VIEW `{{PROJECT_ID}}.{{BQ_DATASET}}.v_return_anomaly_features` AS
WITH order_stats AS (
  SELECT
    customer_id,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNTIF(rev_adj_flg = 'Y') AS adjusted_orders,
    ROUND(SAFE_DIVIDE(COUNTIF(rev_adj_flg = 'Y'), COUNT(DISTINCT order_id)), 4) AS return_rate,
    COUNTIF(net_amount_usd <= 0) AS negative_amount_orders,
    COUNTIF(net_amount_usd > 3000) AS outlier_orders,
    ROUND(AVG(SAFE_DIVIDE(discount_usd, NULLIF(gross_amount_usd, 0))), 4) AS avg_discount_pct,
    ROUND(SUM(CASE WHEN rev_adj_flg = 'N' AND net_amount_usd > 0 THEN net_amount_usd ELSE 0 END), 2) AS clean_net_spend_usd,
    COUNT(DISTINCT product_category) AS distinct_categories
  FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.orders`
  GROUP BY customer_id
),
ticket_stats AS (
  SELECT
    customer_id,
    COUNT(DISTINCT ticket_id) AS total_tickets,
    COUNTIF(issue_category = 'Damaged_Item') AS damaged_item_tickets,
    COUNTIF(issue_category = 'Sizing_Exchange') AS sizing_exchange_tickets,
    COUNTIF(issue_category = 'Refund_Delay') AS refund_delay_tickets,
    COUNTIF(issue_category = 'Billing_Dispute') AS billing_dispute_tickets,
    SUM(is_escalated) AS escalated_tickets,
    ROUND(AVG(resolution_hours), 2) AS avg_resolution_hours,
    ROUND(AVG(csat_score), 2) AS avg_csat_score
  FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.support_tickets`
  GROUP BY customer_id
),
funnel_stats AS (
  SELECT
    customer_id,
    COUNT(DISTINCT event_id) AS web_events_90d,
    COUNTIF(event_type = 'add_to_cart') AS add_to_cart_90d,
    COUNTIF(event_type = 'checkout_start') AS checkout_starts_90d,
    ROUND(SAFE_DIVIDE(COUNTIF(event_type = 'checkout_start'), NULLIF(COUNTIF(event_type = 'add_to_cart'), 0)), 4) AS cart_to_checkout_ratio,
    ROUND(AVG(session_duration_sec), 1) AS avg_session_sec_90d
  FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.web_events`
  GROUP BY customer_id
)
SELECT
  c.customer_id,
  c.region,
  CAST(c.cust_tier_cd AS STRING) AS cust_tier_cd,
  c.primary_channel,
  c.tenure_days,
  COALESCE(o.total_orders, 0) AS total_orders,
  COALESCE(o.adjusted_orders, 0) AS adjusted_orders,
  COALESCE(o.return_rate, 0.0) AS return_rate,
  COALESCE(o.negative_amount_orders, 0) AS negative_amount_orders,
  COALESCE(o.outlier_orders, 0) AS outlier_orders,
  COALESCE(o.avg_discount_pct, 0.0) AS avg_discount_pct,
  COALESCE(o.clean_net_spend_usd, 0.0) AS clean_net_spend_usd,
  COALESCE(o.distinct_categories, 0) AS distinct_categories,
  COALESCE(t.total_tickets, 0) AS total_tickets,
  COALESCE(t.damaged_item_tickets, 0) AS damaged_item_tickets,
  COALESCE(t.sizing_exchange_tickets, 0) AS sizing_exchange_tickets,
  COALESCE(t.refund_delay_tickets, 0) AS refund_delay_tickets,
  COALESCE(t.billing_dispute_tickets, 0) AS billing_dispute_tickets,
  COALESCE(t.escalated_tickets, 0) AS escalated_tickets,
  COALESCE(t.avg_resolution_hours, 0.0) AS avg_resolution_hours,
  COALESCE(t.avg_csat_score, 3.5) AS avg_csat_score,
  COALESCE(f.web_events_90d, 0) AS web_events_90d,
  COALESCE(f.add_to_cart_90d, 0) AS add_to_cart_90d,
  COALESCE(f.checkout_starts_90d, 0) AS checkout_starts_90d,
  COALESCE(f.cart_to_checkout_ratio, 0.0) AS cart_to_checkout_ratio,
  COALESCE(f.avg_session_sec_90d, 0.0) AS avg_session_sec_90d,
  CASE WHEN COALESCE(o.return_rate, 0.0) >= 0.30 THEN 1 ELSE 0 END AS is_high_return_customer,
  c.churned
FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.customers` AS c
LEFT JOIN order_stats AS o USING (customer_id)
LEFT JOIN ticket_stats AS t USING (customer_id)
LEFT JOIN funnel_stats AS f USING (customer_id);

CREATE OR REPLACE VIEW `{{PROJECT_ID}}.{{BQ_DATASET}}.v_category_region_return_matrix` AS
SELECT
  region,
  product_category,
  order_channel,
  COUNT(DISTINCT order_id) AS order_count,
  COUNTIF(rev_adj_flg = 'Y') AS adjusted_orders,
  ROUND(SAFE_DIVIDE(COUNTIF(rev_adj_flg = 'Y'), COUNT(DISTINCT order_id)), 4) AS return_rate,
  COUNTIF(net_amount_usd <= 0) AS glitch_orders,
  COUNTIF(net_amount_usd > 3000) AS outlier_orders,
  ROUND(SUM(gross_amount_usd), 2) AS gross_revenue_usd,
  ROUND(SUM(CASE WHEN rev_adj_flg = 'N' AND net_amount_usd > 0 THEN net_amount_usd ELSE 0 END), 2) AS net_revenue_usd,
  ROUND(AVG(discount_usd), 2) AS avg_discount_usd
FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.orders`
GROUP BY region, product_category, order_channel;
