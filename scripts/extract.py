import logging
from pathlib import Path
import sqlite3
import pandas as pd

from scripts.config_loader import load_config


logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)

RAW_TABLES = {
    "raw_clients": "clients.csv",
    "raw_campaigns": "campaigns.csv",
    "raw_ad_spend": "ad_spend.csv",
    "raw_leads": "leads.csv",
    "raw_conversions": "conversions.csv",
}


def run_extract() -> dict:
    config = load_config()
    raw_dir = Path(config["paths"]["raw_dir"])
    staging_db = Path(config["paths"]["staging_db"])
    staging_db.parent.mkdir(parents=True, exist_ok=True)

    extracted_counts = {}
    with sqlite3.connect(staging_db) as conn:
        for table_name, filename in RAW_TABLES.items():
            csv_path = raw_dir / filename
            if not csv_path.exists():
                raise FileNotFoundError(f"Missing source dataset: {csv_path}")

            df = pd.read_csv(csv_path, keep_default_na=True)
            # Replace tables on each run so repeated DAG runs stay idempotent.
            df.to_sql(table_name, conn, if_exists="replace", index=False)
            extracted_counts[table_name] = len(df)
            logger.info("Extracted %s -> %s (%d rows)", filename, table_name, len(df))

    return extracted_counts


if __name__ == "__main__":
    run_extract()
