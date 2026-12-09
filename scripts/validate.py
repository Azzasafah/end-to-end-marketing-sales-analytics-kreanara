import logging
from pathlib import Path
import sqlite3
import pandas as pd

from scripts.config_loader import load_config


logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)

EXPECTED_SCHEMAS = {
    "raw_clients": [
        "client_id", "company_name", "industry", "monthly_budget_idr",
        "contract_start", "contract_status", "account_manager", "city",
    ],
    "raw_campaigns": [
        "campaign_id", "client_id", "campaign_name", "channel", "start_date",
        "end_date", "budget_idr", "actual_spend_idr", "objective", "status",
    ],
    "raw_ad_spend": [
        "spend_id", "campaign_id", "spend_date", "impressions", "clicks",
        "conversions", "spend_idr", "cpm", "cpc", "ctr",
    ],
    "raw_leads": [
        "lead_id", "campaign_id", "client_id", "created_date", "status",
        "lead_score", "city", "acquisition_channel",
    ],
    "raw_conversions": [
        "conv_id", "lead_id", "campaign_id", "conversion_date",
        "conversion_type", "revenue_idr", "cac_idr",
    ],
}


def run_validate() -> list:
    config = load_config()
    staging_db = Path(config["paths"]["staging_db"])
    if not staging_db.exists():
        raise FileNotFoundError(f"Staging database not found: {staging_db}")

    audit_rows = []
    with sqlite3.connect(staging_db) as conn:
        tables = {}
        for table_name, expected_cols in EXPECTED_SCHEMAS.items():
            df = pd.read_sql_query(f"SELECT * FROM {table_name}", conn)
            missing_cols = set(expected_cols) - set(df.columns)
            if missing_cols:
                raise ValueError(f"{table_name} missing required columns: {sorted(missing_cols)}")
            tables[table_name] = df

        clients = tables["raw_clients"]
        campaigns = tables["raw_campaigns"]
        ad_spend = tables["raw_ad_spend"]
        leads = tables["raw_leads"]
        conversions = tables["raw_conversions"]

        def record(table: str, check: str, affected: int, total: int, severity: str, impact: str):
            pct = round((affected / total) * 100, 2) if total else 0.0
            audit_rows.append({
                "table_name": table,
                "issue_type": check,
                "affected_rows": int(affected),
                "total_rows": int(total),
                "affected_pct": pct,
                "severity": severity,
                "business_impact": impact,
            })

        # Primary key duplicate checks across all five tables.
        pk_map = [
            ("clients", clients, "client_id"),
            ("campaigns", campaigns, "campaign_id"),
            ("ad_spend", ad_spend, "spend_id"),
            ("leads", leads, "lead_id"),
            ("conversions", conversions, "conv_id"),
        ]
        for label, df, pk in pk_map:
            dup_count = int(df[pk].duplicated().sum())
            record(
                label, f"Duplicate primary key ({pk})", dup_count, len(df),
                "High" if dup_count > 0 else "Pass",
                "Double-counted records inflate spend, leads, or revenue.",
            )

        # Channel naming inconsistency in campaigns (e.g. IG vs Instagram).
        non_std_channels = campaigns["channel"].fillna("").str.strip().isin(["IG", "instagram", "ig", "FB", "fb"])
        record(
            "campaigns", "Inconsistent channel naming (IG / casing variants)",
            int(non_std_channels.sum()), len(campaigns),
            "High" if non_std_channels.sum() > 0 else "Pass",
            "Splits Instagram metrics across separate rows and distorts channel ranking.",
        )

        # Campaigns exceeding allocated budget.
        over_budget = campaigns["actual_spend_idr"] > campaigns["budget_idr"]
        record(
            "campaigns", "Campaign spend over budget (actual > budget)",
            int(over_budget.sum()), len(campaigns),
            "Medium" if over_budget.sum() > 0 else "Pass",
            "Signals pacing control gaps that affect client trust and margin.",
        )

        # Missing attribution in leads.
        missing_attr = leads["acquisition_channel"].isna() | (leads["acquisition_channel"].astype(str).str.strip() == "")
        record(
            "leads", "Missing acquisition_channel (UTM blind spot)",
            int(missing_attr.sum()), len(leads),
            "High" if missing_attr.sum() > 0 else "Pass",
            "Hides true lead source and weakens Marketing/Sales attribution claims.",
        )

        # Missing daily conversions in ad_spend.
        missing_conv = ad_spend["conversions"].isna()
        record(
            "ad_spend", "Missing daily conversions value",
            int(missing_conv.sum()), len(ad_spend),
            "Medium" if missing_conv.sum() > 0 else "Pass",
            "Incomplete pixel/event logging understates conversion volume.",
        )

        # Spend mismatch between campaign summary and summed daily ad_spend.
        daily_sum = ad_spend.groupby("campaign_id", as_index=False)["spend_idr"].sum()
        merged_spend = campaigns[["campaign_id", "actual_spend_idr"]].merge(
            daily_sum, on="campaign_id", how="left"
        )
        merged_spend["spend_idr"] = merged_spend["spend_idr"].fillna(0)
        spend_mismatch = (merged_spend["actual_spend_idr"] - merged_spend["spend_idr"]).abs() > 1000
        record(
            "campaigns vs ad_spend", "Spend discrepancy (> Rp 1,000) between tables",
            int(spend_mismatch.sum()), len(campaigns),
            "Medium" if spend_mismatch.sum() > 0 else "Pass",
            "Reconciliation gap between campaign ledger and daily ad platform logs.",
        )

        # Conversion date occurring before lead creation date.
        conv_lead = conversions.merge(leads[["lead_id", "created_date"]], on="lead_id", how="left")
        invalid_dates = pd.to_datetime(conv_lead["conversion_date"]) < pd.to_datetime(conv_lead["created_date"])
        record(
            "conversions vs leads", "Conversion date earlier than lead created_date",
            int(invalid_dates.sum()), len(conversions),
            "Medium" if invalid_dates.sum() > 0 else "Pass",
            "Indicates CRM/tracking timestamp sync issues across sales touchpoints.",
        )

        # Converted leads without a matching revenue row in conversions.
        converted_leads = leads[leads["status"] == "converted"]
        unmatched_converted = ~converted_leads["lead_id"].isin(conversions["lead_id"])
        record(
            "leads vs conversions", "Converted leads missing from conversions table",
            int(unmatched_converted.sum()), len(converted_leads),
            "Medium" if unmatched_converted.sum() > 0 else "Pass",
            "Revenue may be under-reported when closed deals are not logged in conversions.",
        )

        audit_df = pd.DataFrame(audit_rows)
        audit_df.to_sql("audit_data_quality", conn, if_exists="replace", index=False)

    for row in audit_rows:
        logger.info(
            "[%s] %s | %s: %d/%d (%.2f%%)",
            row["severity"], row["table_name"], row["issue_type"],
            row["affected_rows"], row["total_rows"], row["affected_pct"],
        )

    return audit_rows


if __name__ == "__main__":
    run_validate()
