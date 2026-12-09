import logging
from pathlib import Path
import sqlite3
import pandas as pd

from scripts.config_loader import load_config


logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)

LOOKER_EXPORTS = {
    "mart_executive_client_health": ("looker_executive_client_health.csv", "Executive_Client_Health"),
    "mart_campaign_channel_performance": ("looker_campaign_channel_performance.csv", "Campaign_Channel_Perf"),
    "mart_monthly_trend": ("looker_monthly_trend.csv", "Monthly_Trend"),
    "mart_lead_funnel_score": ("looker_lead_funnel_score.csv", "Lead_Funnel_Score"),
    "mart_data_quality_audit": ("looker_data_quality_audit.csv", "Data_Quality_Audit"),
}


def run_load() -> list:
    config = load_config()
    staging_db = Path(config["paths"]["staging_db"])
    processed_dir = Path(config["paths"]["processed_dir"])
    processed_dir.mkdir(parents=True, exist_ok=True)

    excel_filename = config["storage"]["excel_filename"]
    excel_path = processed_dir / excel_filename

    exported_files = []
    with sqlite3.connect(staging_db) as conn:
        # Write all five marts to both standalone CSVs and a multi-sheet workbook for Google Sheets import.
        with pd.ExcelWriter(excel_path, engine="openpyxl") as writer:
            for table_name, (csv_name, sheet_name) in LOOKER_EXPORTS.items():
                df = pd.read_sql_query(f"SELECT * FROM {table_name}", conn)
                csv_path = processed_dir / csv_name
                df.to_csv(csv_path, index=False, encoding="utf-8")
                df.to_excel(writer, sheet_name=sheet_name, index=False)
                exported_files.append(str(csv_path))
                logger.info("Exported %s (%d rows) -> %s", table_name, len(df), csv_name)

    exported_files.append(str(excel_path))
    logger.info("Exported multi-sheet Looker workbook -> %s", excel_path.name)
    return exported_files


if __name__ == "__main__":
    run_load()
