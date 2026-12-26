# Gemini Data Science Agent Playbook — Returns & Anomaly Root-Cause

Copy-paste these prompts into **BigQuery Studio → Data Canvas** or **Colab Enterprise (Gemini Data Science Agent)** to investigate **Segment 2 (Dissatisfied / Return-Heavy Customers)**.

---

## Prompt 1 — Data Canvas: Category × Region Return & Glitch Matrix
**Surface:** BigQuery Studio → **Data Canvas** (`v_category_region_return_matrix`)

```text
Using v_category_region_return_matrix, show the top 15 combinations of region, product_category, and order_channel sorted by return_rate descending. Include order_count, adjusted_orders, glitch_orders, and net_revenue_usd, then visualize a heatmap or grouped bar chart of return_rate by product_category and region.
```

---

## Prompt 2 — Python EDA: Support Friction & Funnel Drop-Off Correlation
**Surface:** Colab Enterprise Notebook → **Gemini in Colab** (Default Python Engine)

```text
Load YOUR_PROJECT_ID.auraretail_ds.v_return_anomaly_features and @support_tickets.
1. Compare average return_rate, glitch orders (negative_amount_orders), and churned rate across customers with Sizing_Exchange, Damaged_Item, and Refund_Delay tickets.
2. Check whether cart_to_checkout_ratio correlates with return_rate or escalated_tickets.
3. Plot a 2-panel seaborn figure: (a) return_rate by product_category/region from v_category_region_return_matrix, and (b) churn rate vs return_rate bucket.
```

---

## Prompt 3 — BigQuery DataFrames 2.0: Zero-Copy High-Return Risk Classifier
**Keyword Trigger:** `"BigQuery DataFrames"` / `"BigFrames"`

```text
Using BigQuery DataFrames (BigFrames), load YOUR_PROJECT_ID:auraretail_ds.v_return_anomaly_features with allow_large_results = False.
1. Engineer server-side ratio features: tickets_per_order and damaged_or_sizing_ratio = (damaged_item_tickets + sizing_exchange_tickets) / GREATEST(total_tickets, 1).
2. Train a bigframes.ml Pipeline with ColumnTransformer and XGBClassifier(auto_class_weights=True) to predict is_high_return_customer.
3. Evaluate on a 20% holdout split and print ROC-AUC, precision, recall, and F1 score.
```

---

## Prompt 4 — BigQuery ML: PCA Anomaly Detection & Shapley Root-Cause XAI
**Keyword Trigger:** `"SQL"` and `"BigQuery ML"`

```text
Using BigQuery ML SQL on YOUR_PROJECT_ID.auraretail_ds.v_return_anomaly_features:
1. Run ML.DETECT_ANOMALIES with contamination = 0.05 on YOUR_PROJECT_ID.auraretail_ds.return_anomaly_pca_v1 and return the top 15 anomalous customers by mean_squared_error.
2. Run ML.GLOBAL_EXPLAIN on YOUR_PROJECT_ID.auraretail_ds.high_return_risk_v1 and plot the top 10 drivers of high return rates.
3. Run ML.EXPLAIN_PREDICT (top 3 features) for customers with clean_net_spend_usd >= 500 to generate a prioritized root-cause intervention list.
```
