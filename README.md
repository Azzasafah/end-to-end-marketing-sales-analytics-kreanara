# End-to-End Marketing, Sales & Client Retention Analytics (Kreanara)

An end-to-end analytics pipeline built with **Docker, Apache Airflow, Python, SQLite SQL, Looker Studio, and Power BI** for **Kreanara**, a digital marketing agency managing 50 clients across 8 industries.

This project demonstrates both technical ETL automation and commercial decision-making across **Business Consulting, Marketing, Sales, and After-Sales (Client Retention)**.

## Key Business Findings (Verified from Dataset)

- **Client portfolio:** 50 clients totaling **Rp 2.72B** in monthly retainer budget (38 active, 7 paused, 5 terminated; 76.0% retention). Fashion E-commerce (Rp 538M/month) and FMCG (Rp 487M/month) lead total budget, while FMCG has the highest churn risk (4 of 8 clients paused or terminated).
- **Geographic concentration:** 66% of clients (33 of 50) are based in Jakarta.
- **Channel standardization impact:** Cleaning 83 mislabeled Instagram rows (`IG`, `instagram`) consolidates Instagram into 199 campaigns (Rp 5.39B spend). After cleaning, **Google** delivers the highest ROAS (0.184x), **LinkedIn** delivers the lowest CPL (Rp 3.61M), **YouTube** balances CPL (Rp 4.53M) and conversion rate (21.83%), and **Facebook** ranks lowest (0.098x ROAS, Rp 6.50M CPL).
- **Sales funnel & lead score:** 45.88% of all 2,500 leads sit in `contacted` (600) or `qualified` (647). Current `lead_score` shows almost no lift between scores 0 and 75 (18.99% to 20.03% conversion rate) and only a modest lift at 76-100 (23.17%).
- **Tracking & data quality gaps:** 20.40% of leads (510) have missing `acquisition_channel` (Rp 381.2M in unattributed revenue), 24.95% of converted leads (128 of 513) lack a matching revenue record in `conversions.csv`, and 24.00% of campaigns (120 of 500) exceeded budget.

## System Architecture

![Kreanara ETL Architecture](docs/architecture.png)

The Airflow DAG (`dags/kreanara_etl.py`) orchestrates four idempotent tasks on a `@daily` schedule with retry handling (`retries=2`):

1. `extract_raw_csvs` (`scripts/extract.py`): Loads 5 CSV files from `datasets/` into SQLite staging (`replace` mode).
2. `validate_data_quality` (`scripts/validate.py`): Checks schema, duplicate keys, channel variants, missing UTMs, missing conversions, budget overruns, and cross-table reconciliation.
3. `transform_and_build_marts` (`scripts/transform.py` + `sql/`): Standardizes channel names with SQL `CASE WHEN` / `REPLACE`, joins all 5 tables into 5 analytics marts, and runs 10 business queries.
4. `load_looker_outputs` (`scripts/load.py`): Exports 5 Looker-ready CSVs and a multi-sheet workbook (`data/processed/Kreanara_Looker_Studio_Data.xlsx`) for one-click Google Sheets import.

## Project Structure

```text
end-to-end-marketing-sales-analytics-kreanara/
├── README.md
├── Dockerfile
├── docker-compose.yaml
├── .env.example
├── requirements.txt
├── dags/
│   └── kreanara_etl.py
├── scripts/
│   ├── config_loader.py
│   ├── extract.py
│   ├── validate.py
│   ├── transform.py
│   └── load.py
├── sql/
│   ├── cleaning_marts.sql
│   └── 10_business_analyses.sql
├── config/
│   └── config.example.yaml
├── datasets/
│   ├── clients.csv
│   ├── campaigns.csv
│   ├── ad_spend.csv
│   ├── leads.csv
│   └── conversions.csv
├── data/
│   └── processed/
│       ├── looker_executive_client_health.csv
│       ├── looker_campaign_channel_performance.csv
│       ├── looker_monthly_trend.csv
│       ├── looker_lead_funnel_score.csv
│       ├── looker_data_quality_audit.csv
│       └── Kreanara_Looker_Studio_Data.xlsx
├── powerbi/
│   ├── kreanara_theme.json
│   ├── dax_measures.dax
│   └── power_query_m.pq
└── docs/
    ├── architecture.png
    ├── business_insights_report.md
    ├── looker_studio_guide.md
    └── powerbi_guide.md
```

## How to Run

### Option 1: Docker + Apache Airflow (Recommended)

1. Copy `.env.example` to `.env` if you want custom local Airflow credentials (default: `admin` / `admin`, port `8088`).
2. Build and start Airflow:
   ```bash
   docker compose up -d --build
   ```
3. Open the Airflow UI at `http://localhost:8088` and sign in.
4. Trigger the `kreanara_etl` DAG from the UI or via CLI:
   ```bash
   docker exec kreanara_airflow airflow dags test kreanara_etl 2025-01-01
   ```

### Option 2: Run ETL Locally with Python

```bash
pip install -r requirements.txt
python -m scripts.extract
python -m scripts.validate
python -m scripts.transform
python -m scripts.load
```

## BI Dashboards & Reports

- **Looker Studio Dashboard:** `[Add Public Looker Studio Dashboard Link Here]` (follow [docs/looker_studio_guide.md](docs/looker_studio_guide.md) to import `data/processed/Kreanara_Looker_Studio_Data.xlsx` into Google Sheets and connect all 5 tabs).
- **Power BI Desktop Setup:** Follow [docs/powerbi_guide.md](docs/powerbi_guide.md) using `powerbi/kreanara_theme.json`, `powerbi/dax_measures.dax`, and `data/processed/Kreanara_Looker_Studio_Data.xlsx`.
- **Full 10-Point Business Consulting Report:** [docs/business_insights_report.md](docs/business_insights_report.md).

## Security & Configuration

Real credentials, `.env`, and `config/config.yaml` are excluded via `.gitignore`. Use `config/config.example.yaml` and `.env.example` as templates for local setup.
