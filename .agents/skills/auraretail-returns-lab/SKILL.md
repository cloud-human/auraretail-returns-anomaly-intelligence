---
name: auraretail-returns-lab
description: >-
  Interactive guided workflow for AuraRetail Returns & Anomaly Root-Cause
  Intelligence (extending `auraretail_ds` with return/glitch views, BigQuery ML
  PCA anomaly detection, BOOSTED_TREE_CLASSIFIER Shapley XAI, and BigFrames 2.0).
---

# AuraRetail Returns & Anomaly Root-Cause Lab

Guide the user step-by-step through deploying and running the **Returns & Anomaly Root-Cause Intelligence** extension on top of `auraretail_ds`.

## Guardrails
1. **Never leak or commit secrets:** Always parameterize `PROJECT_ID` and `BQ_DATASET` via `.env` (gitignored).
2. **Zero-Improvised-SQL Rule:** Always read [`sql/01_returns_and_funnel_views.sql`](../../../sql/01_returns_and_funnel_views.sql) or [`sql/02_bqml_return_anomaly_model.sql`](../../../sql/02_bqml_return_anomaly_model.sql) before quoting table, view, or column names.
3. **One stage at a time:** Confirm each stage succeeds before advancing.

---

## Stage 1 — Deploy New Views & BigQuery ML Models
* **What happens:** Copy `.env.example` → `.env` (using the `PROJECT_ID` and `BQ_DATASET="auraretail_ds"` from Project 1) and run [`infra/deploy_views_and_models.sh`](../../../infra/deploy_views_and_models.sh).
* **What gets created in BigQuery:**
  * Views: `v_return_anomaly_features`, `v_category_region_return_matrix`
  * Models: `return_anomaly_pca_v1` (`PCA` + `ML.DETECT_ANOMALIES`) and `high_return_risk_v1` (`BOOSTED_TREE_CLASSIFIER` + `ENABLE_GLOBAL_EXPLAIN = TRUE`)

## Stage 2 — Category × Region Return & Glitch Discovery (Data Canvas / Python EDA)
* **What happens:** Upload [`notebooks/01_returns_anomaly_dsa_walkthrough.ipynb`](../../../notebooks/01_returns_anomaly_dsa_walkthrough.ipynb) via **BigQuery Explorer → Notebooks → `⋮` → Upload notebook** and run Section 1 (or **Prompt 1 & 2** in [`notebooks/dsa_prompt_playbook.md`](../../../notebooks/dsa_prompt_playbook.md)).
* **What you uncover:** Which `region × product_category × order_channel` combinations drive `rev_adj_flg = 'Y'` returns, negative POS glitches, and `Damaged_Item` / `Sizing_Exchange` support friction.

## Stage 3 — Zero-Copy High-Return Risk Classifier (`BigFrames 2.0`)
* **What happens:** Run Section 2 of the notebook (or **Prompt 3** with `"BigQuery DataFrames"` / `"BigFrames"`), keeping `allow_large_results = False` to engineer `tickets_per_order` and `damaged_or_sizing_ratio` and train an `XGBClassifier` predicting `is_high_return_customer`.

## Stage 4 — BigQuery ML `PCA` Anomalies & Shapley Root-Cause XAI
* **What happens:** Run Section 3 of the notebook (or **Prompt 4** with `"SQL"` and `"BigQuery ML"`) to inspect `ML.DETECT_ANOMALIES` (`contamination = 0.05`), `ML.GLOBAL_EXPLAIN`, and `ML.EXPLAIN_PREDICT` top-3 attributions for `clean_net_spend_usd >= 500`.

## Stage 5 — Local Validation
* Run `python3 tests/validate_repo.py` to verify notebook JSON, SQL placeholders, and zero-secret compliance without cloud spend.
