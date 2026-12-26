#!/usr/bin/env bash
# Deploys the Returns & Anomaly Root-Cause views and BigQuery ML models
# into an existing AuraRetail BigQuery dataset (`auraretail_ds`).
set -euo pipefail

if [[ -f ".env" ]]; then
  # shellcheck disable=SC1091
  source ".env"
fi

PROJECT_ID="${PROJECT_ID:?Set PROJECT_ID in .env or environment}"
BQ_DATASET="${BQ_DATASET:-auraretail_ds}"

echo "==> Step 1: Deploying analytics views into ${PROJECT_ID}.${BQ_DATASET}..."
sed -e "s/{{PROJECT_ID}}/${PROJECT_ID}/g" -e "s/{{BQ_DATASET}}/${BQ_DATASET}/g" \
  sql/01_returns_and_funnel_views.sql | bq --project_id="${PROJECT_ID}" query --use_legacy_sql=false

echo "==> Step 2: Training BigQuery ML PCA anomaly & high-return classifier models..."
sed -e "s/{{PROJECT_ID}}/${PROJECT_ID}/g" -e "s/{{BQ_DATASET}}/${BQ_DATASET}/g" \
  sql/02_bqml_return_anomaly_model.sql | bq --project_id="${PROJECT_ID}" query --use_legacy_sql=false

echo "==> Done! Views and models are live in ${PROJECT_ID}.${BQ_DATASET}."
