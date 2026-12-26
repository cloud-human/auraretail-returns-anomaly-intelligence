-- =============================================================================
-- AuraRetail Return-Heavy & Anomaly Root-Cause BigQuery ML Models
-- 1. return_anomaly_pca_v1  : Unsupervised PCA + ML.DETECT_ANOMALIES
-- 2. high_return_risk_v1    : Supervised BOOSTED_TREE_CLASSIFIER + Shapley XAI
-- =============================================================================

-- 1. Unsupervised Anomaly Detection (PCA)
CREATE OR REPLACE MODEL `{{PROJECT_ID}}.{{BQ_DATASET}}.return_anomaly_pca_v1`
OPTIONS(
  MODEL_TYPE = 'PCA',
  NUM_PRINCIPAL_COMPONENTS = 4,
  SCALE_FEATURES = TRUE
) AS
SELECT
  total_orders,
  adjusted_orders,
  return_rate,
  negative_amount_orders,
  outlier_orders,
  avg_discount_pct,
  clean_net_spend_usd,
  total_tickets,
  damaged_item_tickets,
  sizing_exchange_tickets,
  refund_delay_tickets,
  avg_resolution_hours,
  avg_csat_score,
  cart_to_checkout_ratio
FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.v_return_anomaly_features`;

-- Flag top 5% anomalous return / glitch customers
SELECT
  customer_id,
  region,
  return_rate,
  negative_amount_orders,
  outlier_orders,
  total_tickets,
  churned,
  is_anomaly,
  ROUND(mean_squared_error, 4) AS anomaly_mse
FROM ML.DETECT_ANOMALIES(
  MODEL `{{PROJECT_ID}}.{{BQ_DATASET}}.return_anomaly_pca_v1`,
  STRUCT(0.05 AS contamination),
  (
    SELECT *
    FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.v_return_anomaly_features`
  )
)
WHERE is_anomaly = TRUE
ORDER BY mean_squared_error DESC
LIMIT 25;

-- 2. Supervised High-Return Risk Classifier (return_rate >= 30%)
CREATE OR REPLACE MODEL `{{PROJECT_ID}}.{{BQ_DATASET}}.high_return_risk_v1`
OPTIONS(
  MODEL_TYPE = 'BOOSTED_TREE_CLASSIFIER',
  INPUT_LABEL_COLS = ['is_high_return_customer'],
  AUTO_CLASS_WEIGHTS = TRUE,
  ENABLE_GLOBAL_EXPLAIN = TRUE,
  MAX_ITERATIONS = 25,
  DATA_SPLIT_METHOD = 'AUTO_SPLIT'
) AS
SELECT
  region,
  cust_tier_cd,
  primary_channel,
  tenure_days,
  total_orders,
  avg_discount_pct,
  clean_net_spend_usd,
  distinct_categories,
  total_tickets,
  damaged_item_tickets,
  sizing_exchange_tickets,
  refund_delay_tickets,
  billing_dispute_tickets,
  escalated_tickets,
  avg_resolution_hours,
  avg_csat_score,
  web_events_90d,
  add_to_cart_90d,
  checkout_starts_90d,
  cart_to_checkout_ratio,
  avg_session_sec_90d,
  is_high_return_customer
FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.v_return_anomaly_features`;

-- Evaluate classifier
SELECT *
FROM ML.EVALUATE(MODEL `{{PROJECT_ID}}.{{BQ_DATASET}}.high_return_risk_v1`);

-- Global feature attributions (what drives high return rates?)
SELECT *
FROM ML.GLOBAL_EXPLAIN(MODEL `{{PROJECT_ID}}.{{BQ_DATASET}}.high_return_risk_v1`)
ORDER BY attribution DESC;

-- Per-customer root-cause explanations for at-risk customers
SELECT
  customer_id,
  predicted_is_high_return_customer,
  ROUND(predicted_is_high_return_customer_probs[OFFSET(0)].prob, 4) AS high_return_prob,
  top_feature_attributions
FROM ML.EXPLAIN_PREDICT(
  MODEL `{{PROJECT_ID}}.{{BQ_DATASET}}.high_return_risk_v1`,
  (
    SELECT *
    FROM `{{PROJECT_ID}}.{{BQ_DATASET}}.v_return_anomaly_features`
    WHERE clean_net_spend_usd >= 500
  ),
  STRUCT(3 AS top_k_features)
)
WHERE predicted_is_high_return_customer = 1
ORDER BY high_return_prob DESC
LIMIT 20;
