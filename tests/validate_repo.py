#!/usr/bin/env python3
"""Local validation checks for auraretail-returns-anomaly-intelligence (no cloud spend)."""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> None:
    required_files = [
        ".env.example",
        ".gitignore",
        "README.md",
        "requirements.txt",
        "infra/deploy_views_and_models.sh",
        "sql/01_returns_and_funnel_views.sql",
        "sql/02_bqml_return_anomaly_model.sql",
        "notebooks/01_returns_anomaly_dsa_walkthrough.ipynb",
        "notebooks/dsa_prompt_playbook.md",
        ".agents/skills/auraretail-returns-lab/SKILL.md",
    ]
    for rel in required_files:
        path = ROOT / rel
        assert path.exists(), f"Missing required file: {rel}"

    # 1. Validate notebook JSON & cell structure
    nb_path = ROOT / "notebooks/01_returns_anomaly_dsa_walkthrough.ipynb"
    nb = json.loads(nb_path.read_text(encoding="utf-8"))
    assert nb.get("nbformat") == 4, "Notebook must be nbformat 4"
    assert len(nb.get("cells", [])) >= 6, "Expected at least 6 cells in walkthrough notebook"

    # 2. Validate SQL placeholders and required objects
    sql_views = (ROOT / "sql/01_returns_and_funnel_views.sql").read_text(encoding="utf-8")
    assert "v_return_anomaly_features" in sql_views
    assert "v_category_region_return_matrix" in sql_views
    assert "{{PROJECT_ID}}" in sql_views and "{{BQ_DATASET}}" in sql_views

    sql_models = (ROOT / "sql/02_bqml_return_anomaly_model.sql").read_text(encoding="utf-8")
    assert "return_anomaly_pca_v1" in sql_models
    assert "high_return_risk_v1" in sql_models
    assert "ML.DETECT_ANOMALIES" in sql_models
    assert "ML.EXPLAIN_PREDICT" in sql_models

    # 3. Zero-secret / no hardcoded real credentials check
    secret_patterns = [r"AIza[0-9A-Za-z\-_]{35}", r"BEGIN (RSA |EC )?PRIVATE KEY", r"ya29\.[0-9A-Za-z\-_]+"]
    for path in ROOT.rglob("*"):
        if path.is_file() and ".git" not in path.parts and path != Path(__file__).resolve():
            text = path.read_text(encoding="utf-8", errors="ignore")
            for pat in secret_patterns:
                assert not re.search(pat, text), f"Sensitive or hardcoded value ({pat}) found in {path}"

    print("All local validation checks passed!")


if __name__ == "__main__":
    main()
