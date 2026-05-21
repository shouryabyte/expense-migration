import json
from pathlib import Path

import pandas as pd
import plotly.express as px
import streamlit as st


# ============================================================
# PAGE CONFIG
# ============================================================

st.set_page_config(
    page_title="Expense Migration Audit Dashboard",
    page_icon="📊",
    layout="wide",
    initial_sidebar_state="expanded"
)

DATA_DIR = Path(__file__).resolve().parent / "data"


# ============================================================
# LOAD DATA
# ============================================================

@st.cache_data
def load_data():
    clean_path = DATA_DIR / "cleaned_expenses.csv"
    excluded_path = DATA_DIR / "excluded_rows.csv"
    ai_path = DATA_DIR / "ai_classification_output.csv"
    summary_path = DATA_DIR / "quality_report_summary.json"

    if not clean_path.exists():
        st.error("Missing `cleaned_expenses.csv` inside `app/data/`.")
        st.stop()

    clean = pd.read_csv(clean_path)

    if excluded_path.exists():
        excluded = pd.read_csv(excluded_path)
    else:
        excluded = pd.DataFrame()

    if ai_path.exists():
        ai = pd.read_csv(ai_path)
    else:
        ai = pd.DataFrame()

    if summary_path.exists():
        with open(summary_path, "r", encoding="utf-8") as f:
            summary = json.load(f)
    else:
        summary = {}

    return clean, excluded, ai, summary


clean, excluded, ai, summary = load_data()


# ============================================================
# SAFE HELPERS
# ============================================================

def safe_numeric(df, col):
    if col in df.columns:
        return pd.to_numeric(df[col], errors="coerce").fillna(0)
    return pd.Series(0, index=df.index)


def safe_bool(df, col):
    if col not in df.columns:
        return pd.Series(False, index=df.index)

    return (
        df[col]
        .astype(str)
        .str.lower()
        .isin(["true", "1", "yes", "y"])
    )


def safe_text(df, col):
    if col in df.columns:
        return df[col].fillna("(Missing)").astype(str)
    return pd.Series("(Missing)", index=df.index)


def money(value):
    try:
        return f"₹{float(value):,.2f}"
    except Exception:
        return "₹0.00"


def apply_multiselect_filter(df, column, label):
    """
    Default behaviour:
    - No selection means include all values.
    - This prevents the dashboard from accidentally hiding rows by default.
    """
    if column not in df.columns:
        return df

    df = df.copy()
    temp_col = f"__{column}_filter"
    df[temp_col] = df[column].fillna("(Missing)").astype(str)

    options = sorted(df[temp_col].unique())

    selected = st.sidebar.multiselect(
        label,
        options,
        default=[],
        help="Leave empty to include all values."
    )

    if selected:
        df = df[df[temp_col].isin(selected)]

    df = df.drop(columns=[temp_col], errors="ignore")
    return df


# ============================================================
# BASIC TYPE CLEANUP
# ============================================================

if "amount_inr" in clean.columns:
    clean["amount_inr"] = pd.to_numeric(clean["amount_inr"], errors="coerce").fillna(0)
else:
    clean["amount_inr"] = 0

if "entry_date" in clean.columns:
    clean["entry_date"] = pd.to_datetime(clean["entry_date"], errors="coerce")

if "amount_inr" in excluded.columns:
    excluded["amount_inr"] = pd.to_numeric(excluded["amount_inr"], errors="coerce").fillna(0)

if not ai.empty:
    for col in ["ai_confidence", "confidence"]:
        if col in ai.columns:
            ai[col] = pd.to_numeric(ai[col], errors="coerce")


# ============================================================
# HEADER
# ============================================================

st.title("Expense Migration Audit Dashboard")
st.caption(
    "Finance data migration audit, cleaning results, data-quality issues, "
    "flagged transactions, and AI-powered classification insights."
)


# ============================================================
# SIDEBAR FILTERS
# ============================================================

st.sidebar.header("Filters")
st.sidebar.caption("Leave filters empty to include all records.")

filtered = clean.copy()

# Department is not always present in the cleaned output, so use cost center as fallback.
if "department" in filtered.columns:
    filtered = apply_multiselect_filter(filtered, "department", "Department")
elif "department_clean" in filtered.columns:
    filtered = apply_multiselect_filter(filtered, "department_clean", "Department")
elif "cost_center" in filtered.columns:
    filtered = apply_multiselect_filter(filtered, "cost_center", "Cost Center")

filtered = apply_multiselect_filter(filtered, "category", "Category")
filtered = apply_multiselect_filter(filtered, "vendor_canonical", "Vendor")
filtered = apply_multiselect_filter(filtered, "approval_status", "Approval Status")
filtered = apply_multiselect_filter(filtered, "original_currency", "Currency")

# Optional date filter
if "entry_date" in filtered.columns and filtered["entry_date"].notna().any():
    min_date = filtered["entry_date"].min().date()
    max_date = filtered["entry_date"].max().date()

    date_range = st.sidebar.date_input(
        "Entry Date Range",
        value=(min_date, max_date),
        min_value=min_date,
        max_value=max_date
    )

    if isinstance(date_range, tuple) and len(date_range) == 2:
        start_date, end_date = date_range
        filtered = filtered[
            (filtered["entry_date"].dt.date >= start_date)
            & (filtered["entry_date"].dt.date <= end_date)
        ]


# ============================================================
# TABS
# ============================================================

tab1, tab2, tab3, tab4, tab5, tab6 = st.tabs([
    "Executive Summary",
    "Spend Insights",
    "Data Quality Audit",
    "Flagged Transactions",
    "AI Classification Review",
    "Raw Data Explorer"
])


# ============================================================
# TAB 1 — EXECUTIVE SUMMARY
# ============================================================

with tab1:
    st.header("Executive Summary")

    total_spend = filtered["amount_inr"].sum()
    total_transactions = len(filtered)
    total_clean_rows = len(clean)
    excluded_rows = len(excluded)

    flagged_count = int(safe_bool(filtered, "is_flagged").sum())
    personal_count = int(safe_bool(filtered, "is_personal").sum())
    duplicate_count = int(safe_bool(filtered, "is_duplicate").sum())

    unique_vendors = (
        filtered["vendor_canonical"].nunique()
        if "vendor_canonical" in filtered.columns
        else 0
    )

    unique_submitters = (
        filtered["submitted_by"].nunique()
        if "submitted_by" in filtered.columns
        else 0
    )

    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Cleaned Transactions", f"{total_transactions:,}")
    c2.metric("Total INR Spend", money(total_spend))
    c3.metric("Excluded Rows", f"{excluded_rows:,}")
    c4.metric("Flagged Transactions", f"{flagged_count:,}")

    c5, c6, c7, c8 = st.columns(4)
    c5.metric("Personal Expenses", f"{personal_count:,}")
    c6.metric("Duplicate Transactions", f"{duplicate_count:,}")
    c7.metric("Unique Vendors", f"{unique_vendors:,}")
    c8.metric("Unique Submitters", f"{unique_submitters:,}")

    st.info(
        f"Current filtered view shows **{total_transactions:,}** rows out of "
        f"**{total_clean_rows:,}** cleaned transactions."
    )

    st.subheader("Business Flag Summary")

    if summary.get("business_flags"):
        flags = summary["business_flags"]

        flag_df = pd.DataFrame([
    {
        "Metric": "Confirmed Personal Expenses",
        "Value": flags.get("confirmed_personal_expenses", 0)
    },
    {
        "Metric": "Confirmed Duplicates",
        "Value": flags.get("confirmed_duplicates", 0)
    },
    {
        "Metric": "Unresolved Amount Blockers",
        "Value": flags.get("confirmed_unresolved_amounts", 0)
    },
    {
        "Metric": "Blank Pipeline Rows",
        "Value": flags.get("confirmed_blank_pipeline_rows", 0)
    },
    {
        "Metric": "Flagged Transactions",
        "Value": flags.get("flagged_transactions", 0)
    },
])

        st.dataframe(flag_df, use_container_width=True, hide_index=True)
    else:
        st.warning("No business flag summary found. Showing values calculated from cleaned data.")


# ============================================================
# TAB 2 — SPEND INSIGHTS
# ============================================================

with tab2:
    st.header("Spend Insights")

    if filtered.empty:
        st.warning("No records match the selected filters.")
    else:
        col1, col2 = st.columns(2)

        if "category" in filtered.columns:
            category_spend = (
                filtered
                .groupby("category", as_index=False)["amount_inr"]
                .sum()
                .sort_values("amount_inr", ascending=False)
            )

            fig = px.pie(
                category_spend,
                names="category",
                values="amount_inr",
                title="Spend by Category"
            )
            col1.plotly_chart(fig, use_container_width=True)

        if "vendor_canonical" in filtered.columns:
            vendor_spend = (
                filtered
                .groupby("vendor_canonical", as_index=False)["amount_inr"]
                .sum()
                .sort_values("amount_inr", ascending=False)
                .head(10)
            )

            fig = px.bar(
                vendor_spend,
                x="vendor_canonical",
                y="amount_inr",
                title="Top 10 Vendors by Spend",
                labels={
                    "vendor_canonical": "Vendor",
                    "amount_inr": "Spend in INR"
                }
            )
            col2.plotly_chart(fig, use_container_width=True)

        col3, col4 = st.columns(2)

        if "cost_center" in filtered.columns:
            cc_spend = (
                filtered
                .groupby("cost_center", as_index=False)["amount_inr"]
                .sum()
                .sort_values("amount_inr", ascending=False)
            )

            fig = px.bar(
                cc_spend,
                x="cost_center",
                y="amount_inr",
                title="Spend by Cost Center",
                labels={
                    "cost_center": "Cost Center",
                    "amount_inr": "Spend in INR"
                }
            )
            col3.plotly_chart(fig, use_container_width=True)

        if "original_currency" in filtered.columns:
            currency_spend = (
                filtered
                .groupby("original_currency", as_index=False)["amount_inr"]
                .sum()
                .sort_values("amount_inr", ascending=False)
            )

            fig = px.bar(
                currency_spend,
                x="original_currency",
                y="amount_inr",
                title="Currency-wise INR Spend",
                labels={
                    "original_currency": "Original Currency",
                    "amount_inr": "Spend in INR"
                }
            )
            col4.plotly_chart(fig, use_container_width=True)

        if "entry_date" in filtered.columns:
            monthly = filtered.dropna(subset=["entry_date"]).copy()

            if not monthly.empty:
                monthly["month"] = monthly["entry_date"].dt.to_period("M").astype(str)

                monthly_spend = (
                    monthly
                    .groupby("month", as_index=False)["amount_inr"]
                    .sum()
                    .sort_values("month")
                )

                fig = px.line(
                    monthly_spend,
                    x="month",
                    y="amount_inr",
                    markers=True,
                    title="Monthly Spend Trend",
                    labels={
                        "month": "Month",
                        "amount_inr": "Spend in INR"
                    }
                )
                st.plotly_chart(fig, use_container_width=True)


# ============================================================
# TAB 3 — DATA QUALITY AUDIT
# ============================================================

with tab3:
    st.header("Data Quality Audit")

    c1, c2, c3 = st.columns(3)

    c1.metric("Source Rows", f"{summary.get('total_rows_in_source', 'N/A')}")
    c2.metric("Rows Loaded", f"{summary.get('rows_loaded', len(clean)):,}")
    c3.metric("Rows Excluded", f"{summary.get('rows_excluded', len(excluded)):,}")

    if summary.get("summary"):
        st.subheader("Issues by Severity")

        severity_df = pd.DataFrame(
            list(summary["summary"].items()),
            columns=["severity", "count"]
        )

        fig = px.pie(
            severity_df,
            names="severity",
            values="count",
            title="Issues by Severity"
        )
        st.plotly_chart(fig, use_container_width=True)

        st.dataframe(severity_df, use_container_width=True, hide_index=True)

    if summary.get("issue_type_counts"):
        st.subheader("Top Issue Types")

        issue_df = (
            pd.DataFrame(
                list(summary["issue_type_counts"].items()),
                columns=["issue_type", "count"]
            )
            .sort_values("count", ascending=False)
            .head(20)
        )

        fig = px.bar(
            issue_df,
            x="issue_type",
            y="count",
            title="Top 20 Data Quality Issue Types",
            labels={
                "issue_type": "Issue Type",
                "count": "Count"
            }
        )
        st.plotly_chart(fig, use_container_width=True)

        st.dataframe(issue_df, use_container_width=True, hide_index=True)

    if not excluded.empty:
        st.subheader("Excluded Rows Analysis")

        if "_exclude_reason" in excluded.columns:
            reason_df = excluded["_exclude_reason"].value_counts().reset_index()
            reason_df.columns = ["reason", "count"]

            fig = px.bar(
                reason_df,
                x="reason",
                y="count",
                title="Excluded Rows by Reason",
                labels={
                    "reason": "Exclusion Reason",
                    "count": "Count"
                }
            )
            st.plotly_chart(fig, use_container_width=True)

            st.dataframe(reason_df, use_container_width=True, hide_index=True)

        st.subheader("Excluded Rows Sample")
        st.dataframe(excluded.head(200), use_container_width=True)


# ============================================================
# TAB 4 — FLAGGED TRANSACTIONS
# ============================================================

with tab4:
    st.header("Flagged Transactions")

    flagged = filtered[safe_bool(filtered, "is_flagged")]

    st.metric("Flagged Transactions", f"{len(flagged):,}")

    if flagged.empty:
        st.success("No flagged transactions found for the selected filters.")
    else:
        st.download_button(
            label="Download Flagged Transactions CSV",
            data=flagged.to_csv(index=False).encode("utf-8"),
            file_name="flagged_transactions.csv",
            mime="text/csv"
        )

        st.subheader("All Flagged Transactions")
        st.dataframe(flagged, use_container_width=True)

        if "is_personal" in flagged.columns:
            personal_rows = flagged[safe_bool(flagged, "is_personal")]
            st.subheader("Confirmed Personal Expenses")
            st.write(f"Rows: {len(personal_rows):,}")
            st.dataframe(personal_rows, use_container_width=True)

        if "is_personal_candidate" in flagged.columns:
            candidate_rows = filtered[safe_bool(filtered, "is_personal_candidate")]
            st.subheader("Personal Expense Candidates")
            st.write(f"Rows: {len(candidate_rows):,}")
            st.dataframe(candidate_rows, use_container_width=True)

        if "is_duplicate" in flagged.columns:
            duplicate_rows = flagged[safe_bool(flagged, "is_duplicate")]
            st.subheader("Duplicate Transactions")
            st.write(f"Rows: {len(duplicate_rows):,}")
            st.dataframe(duplicate_rows, use_container_width=True)


# ============================================================
# TAB 5 — AI CLASSIFICATION REVIEW
# ============================================================

with tab5:
    st.header("AI Classification Review")

    if ai.empty:
        st.info("AI classification output file was not found.")
    else:
        st.metric("AI Classified Rows", f"{len(ai):,}")

        category_col = None
        for possible in ["ai_category", "category"]:
            if possible in ai.columns:
                category_col = possible
                break

        confidence_col = None
        for possible in ["ai_confidence", "confidence"]:
            if possible in ai.columns:
                confidence_col = possible
                break

        reasoning_col = None
        for possible in ["ai_reasoning", "reasoning"]:
            if possible in ai.columns:
                reasoning_col = possible
                break

        if category_col:
            st.subheader("AI Category Distribution")

            cat_df = ai[category_col].value_counts().reset_index()
            cat_df.columns = ["category", "count"]

            fig = px.bar(
                cat_df,
                x="category",
                y="count",
                title="AI Category Distribution",
                labels={
                    "category": "AI Category",
                    "count": "Count"
                }
            )
            st.plotly_chart(fig, use_container_width=True)

            st.dataframe(cat_df, use_container_width=True, hide_index=True)

        if confidence_col:
            st.subheader("AI Confidence Distribution")

            ai[confidence_col] = pd.to_numeric(ai[confidence_col], errors="coerce")

            fig = px.histogram(
                ai,
                x=confidence_col,
                nbins=20,
                title="AI Confidence Distribution",
                labels={
                    confidence_col: "Confidence"
                }
            )
            st.plotly_chart(fig, use_container_width=True)

            st.subheader("Low Confidence Classifications")

            low_conf = ai[ai[confidence_col] < 0.75].copy()

            st.write(f"Rows with confidence below 0.75: {len(low_conf):,}")

            preferred_cols = [
                "txn_ref",
                "description",
                category_col,
                confidence_col,
                reasoning_col
            ]

            preferred_cols = [c for c in preferred_cols if c and c in low_conf.columns]

            if preferred_cols:
                st.dataframe(low_conf[preferred_cols].head(300), use_container_width=True)
            else:
                st.dataframe(low_conf.head(300), use_container_width=True)


# ============================================================
# TAB 6 — RAW DATA EXPLORER
# ============================================================

with tab6:
    st.header("Raw Data Explorer")

    st.subheader("Cleaned Expenses")
    st.write(f"Rows: {len(clean):,}")
    st.dataframe(clean, use_container_width=True)

    st.subheader("Excluded Rows")
    st.write(f"Rows: {len(excluded):,}")
    st.dataframe(excluded, use_container_width=True)

    st.subheader("AI Classification Output")
    st.write(f"Rows: {len(ai):,}")
    st.dataframe(ai, use_container_width=True)