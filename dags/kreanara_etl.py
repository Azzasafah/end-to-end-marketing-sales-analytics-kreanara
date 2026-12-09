from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.python import PythonOperator

from scripts.extract import run_extract
from scripts.validate import run_validate
from scripts.transform import run_transform
from scripts.load import run_load


default_args = {
    "owner": "kreanara_analytics",
    "depends_on_past": False,
    "retries": 2,
    "retry_delay": timedelta(minutes=2),
}

with DAG(
    dag_id="kreanara_etl",
    description="Daily ETL pipeline for Kreanara agency marketing, sales, and client retention analytics",
    default_args=default_args,
    start_date=datetime(2025, 1, 1),
    schedule="@daily",
    catchup=False,
    # Prevent overlapping runs from contending on the local SQLite staging database.
    max_active_runs=1,
    tags=["kreanara", "marketing", "sales", "after-sales", "etl"],
) as dag:
    extract_task = PythonOperator(
        task_id="extract_raw_csvs",
        python_callable=run_extract,
    )

    validate_task = PythonOperator(
        task_id="validate_data_quality",
        python_callable=run_validate,
    )

    transform_task = PythonOperator(
        task_id="transform_and_build_marts",
        python_callable=run_transform,
    )

    load_task = PythonOperator(
        task_id="load_looker_outputs",
        python_callable=run_load,
    )

    extract_task >> validate_task >> transform_task >> load_task
