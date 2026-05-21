# Expense Migration Assessment

This project audits, cleans, validates, and visualises a dirty April 2026 expense migration dataset for an AI-native ERP and finance platform.

## Project Components

- Data cleaning and audit notebook
- Full quality report JSON
- AI-powered expense classification output
- PostgreSQL DB Fiddle schema population and analytics queries
- Streamlit dashboard for business insights

## Final Outputs

- `expense_migration_assessment_SUBMISSION.ipynb`
- `cleaned_expenses.csv`
- `excluded_rows.csv`
- `quality_report.json`
- `ai_classification_output.csv`
- `phase2_db_fiddle_CORRECTED.sql`
- `app/` Streamlit dashboard

## Dashboard

Run locally:

```bash
cd app
pip install -r requirements.txt
streamlit run app.py