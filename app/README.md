# Expense Migration Audit Dashboard

This Streamlit dashboard visualises the cleaned April 2026 expense migration output.

## Features

- Executive summary KPIs
- Spend by category, vendor, cost center, and currency
- Monthly spend trend
- Data quality issue summary
- Excluded rows analysis
- Flagged transaction review
- AI classification review
- Raw data explorer

## Required Files

Place these files inside `app/data/`:

- `cleaned_expenses.csv`
- `excluded_rows.csv`
- `ai_classification_output.csv`
- `quality_report_summary.json`

## Run Locally

```bash
pip install -r requirements.txt
streamlit run app.py