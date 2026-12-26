# AuraRetail Returns & Anomaly Root-Cause Intelligence

> **Skill Ville Extension of [Project 1: Gemini Data Science Agent](https://github.com/AbiramiSukumaran/project-01-data-science-agent)**

During Project 1's behavioral segmentation, **Segment 2 (Dissatisfied / Return-Heavy Customers)** stood out with a **67.79% return rate** and **43.70% churn rate**. This repository extends the `auraretail_ds` BigQuery dataset with a dedicated **Returns, POS-Glitch & Funnel-Dropoff Root-Cause Pipeline** across BigQuery Studio, BigQuery DataFrames 2.0 (`bigframes`), BigQuery ML (`PCA` + `BOOSTED_TREE_CLASSIFIER`), and the Gemini Data Science Agent.

---

## What Was Implemented Newly

### 1. New BigQuery Analytics Views (`sql/01_returns_and_funnel_views.sql`)
- **`v_return_anomaly_features`** — Customer-level feature view combining:
  - **Order & Hygiene Signals:** `total_orders`, `adjusted_orders` (`rev_adj_flg = 'Y'`), `return_rate`, `negative_amount_orders` (`net_amount_usd <= 0`), `outlier_orders` (`net_amount_usd > 3000`), `avg_discount_pct`, `clean_net_spend_usd`, `distinct_categories`, and binary target `is_high_return_customer` (`return_rate >= 0.30`).
  - **Support Friction Signals:** `total_tickets`, `damaged_item_tickets`, `sizing_exchange_tickets`, `refund_delay_tickets`, `billing_dispute_tickets`, `escalated_tickets`, `avg_resolution_hours`, `avg_csat_score`.
  - **Web Funnel Signals:** `web_events_90d`, `add_to_cart_90d`, `checkout_starts_90d`, `cart_to_checkout_ratio`, `avg_session_sec_90d`.
- **`v_category_region_return_matrix`** — Multi-dimensional breakdown by `region × product_category × order_channel` showing `order_count`, `adjusted_orders`, `return_rate`, `glitch_orders`, `outlier_orders`, `gross_revenue_usd`, `net_revenue_usd`, and `avg_discount_usd`.

### 2. New BigQuery ML Models (`sql/02_bqml_return_anomaly_model.sql`)
- **`return_anomaly_pca_v1`** (`MODEL_TYPE = 'PCA'`, `NUM_PRINCIPAL_COMPONENTS = 4`, `SCALE_FEATURES = TRUE`) — Unsupervised anomaly detection using `ML.DETECT_ANOMALIES(..., STRUCT(0.05 AS contamination))` to surface the top anomalous return/glitch customers by `mean_squared_error`.
- **`high_return_risk_v1`** (`MODEL_TYPE = 'BOOSTED_TREE_CLASSIFIER'`, `AUTO_CLASS_WEIGHTS = TRUE`, `ENABLE_GLOBAL_EXPLAIN = TRUE`) — Supervised high-return risk classifier with `ML.EVALUATE`, `ML.GLOBAL_EXPLAIN`, and per-customer `ML.EXPLAIN_PREDICT` (top 3 root-cause features for `clean_net_spend_usd >= 500`).

### 3. Interactive Walkthrough, DSA Playbook & Guided Skill
- **Walkthrough Notebook:** [`notebooks/01_returns_anomaly_dsa_walkthrough.ipynb`](notebooks/01_returns_anomaly_dsa_walkthrough.ipynb) — Category × Region return heatmap (`seaborn`), zero-copy BigFrames 2.0 `XGBClassifier` (`allow_large_results = False`), `ML.DETECT_ANOMALIES`, and `ML.GLOBAL_EXPLAIN` attribution plot.
- **Gemini DSA Prompt Playbook:** [`notebooks/dsa_prompt_playbook.md`](notebooks/dsa_prompt_playbook.md) — Engine-routed prompts for Data Canvas, Python EDA, BigFrames 2.0, and BigQuery ML.
- **Interactive Agent Skill:** [`.agents/skills/auraretail-returns-lab/SKILL.md`](.agents/skills/auraretail-returns-lab/SKILL.md) — Step-by-step guided lab skill for Antigravity / AI coding agents.

---

## Repository Structure

```text
auraretail-returns-anomaly-intelligence/
├── .agents/skills/auraretail-returns-lab/
│   └── SKILL.md                                  # Interactive guided lab skill
├── infra/
│   └── deploy_views_and_models.sh                # Deploys views & BQML models via bq CLI
├── notebooks/
│   ├── 01_returns_anomaly_dsa_walkthrough.ipynb  # Runnable BigQuery Studio / Colab Enterprise notebook
│   └── dsa_prompt_playbook.md                    # Copy-paste DSA prompts by execution engine
├── sql/
│   ├── 01_returns_and_funnel_views.sql           # v_return_anomaly_features & v_category_region_return_matrix
│   └── 02_bqml_return_anomaly_model.sql          # PCA anomaly detection & BOOSTED_TREE_CLASSIFIER + XAI
├── tests/
│   └── validate_repo.py                          # Zero-spend local validation (JSON, SQL, zero-secrets)
├── .env.example
├── .gitignore
├── README.md
└── requirements.txt
```

---

## Quickstart
1. Ensure `auraretail_ds` is populated in BigQuery (from Project 1).
2. Configure `.env`:
   ```bash
   cp .env.example .env
   # Set PROJECT_ID, REGION, BQ_DATASET="auraretail_ds"
   ```
3. Deploy the views & BigQuery ML models:
   ```bash
   chmod +x infra/deploy_views_and_models.sh
   ./infra/deploy_views_and_models.sh
   ```
4. Upload `notebooks/01_returns_anomaly_dsa_walkthrough.ipynb` via **BigQuery Studio → Explorer → Notebooks → `⋮` → Upload notebook** and run it (or drive it with `notebooks/dsa_prompt_playbook.md`).
5. Run local validation (no cloud spend):
   ```bash
   python3 tests/validate_repo.py
   ```
