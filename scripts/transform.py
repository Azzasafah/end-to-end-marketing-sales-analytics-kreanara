import json
import logging
from pathlib import Path
import sqlite3
import pandas as pd

from scripts.config_loader import load_config


logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)


def parse_named_queries(sql_text: str) -> dict:
    # Split 10_business_analyses.sql by "-- <query_name>" markers.
    queries = {}
    current_name = None
    buffer = []

    for line in sql_text.splitlines():
        stripped = line.strip()
        if stripped.startswith("-- ") and "_" in stripped[3:] and " " not in stripped[3:]:
            if current_name and buffer:
                queries[current_name] = "\n".join(buffer).strip().rstrip(";")
            current_name = stripped[3:].strip()
            buffer = []
        elif current_name is not None:
            buffer.append(line)

    if current_name and buffer:
        queries[current_name] = "\n".join(buffer).strip().rstrip(";")

    return queries


def run_transform() -> dict:
    config = load_config()
    staging_db = Path(config["paths"]["staging_db"])
    sql_dir = Path(config["paths"]["sql_dir"])

    cleaning_sql = (sql_dir / "cleaning_marts.sql").read_text(encoding="utf-8")
    analyses_sql = (sql_dir / "10_business_analyses.sql").read_text(encoding="utf-8")

    summary = {}
    with sqlite3.connect(staging_db) as conn:
        conn.executescript(cleaning_sql)
        logger.info("Executed cleaning_marts.sql and built 5 analytics marts.")

        named_queries = parse_named_queries(analyses_sql)
        for name, query in named_queries.items():
            df = pd.read_sql_query(query, conn)
            df.to_sql(f"analysis_{name}", conn, if_exists="replace", index=False)
            summary[name] = {
                "rows": len(df),
                "preview": df.head(5).to_dict(orient="records"),
            }
            logger.info("Built analysis_%s (%d rows)", name, len(df))

    staging_summary_path = staging_db.parent / "analysis_summary.json"
    staging_summary_path.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    return summary


if __name__ == "__main__":
    run_transform()
