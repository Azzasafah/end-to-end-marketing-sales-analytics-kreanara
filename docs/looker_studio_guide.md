# Looker Studio Setup Guide (Kreanara Analytics)

This guide walks through connecting the ETL output in `data/processed/` to Looker Studio in under 20 minutes using a standard Google account.

## 1. Upload the Looker-ready workbook to Google Sheets

1. Open Google Drive and upload `data/processed/Kreanara_Looker_Studio_Data.xlsx`.
2. Open the uploaded file in Google Sheets, then click **File > Save as Google Sheets**.
3. Confirm that all five tabs exist and have clean header rows:
   - `Executive_Client_Health` (50 rows)
   - `Campaign_Channel_Perf` (500 rows)
   - `Monthly_Trend` (39 rows)
   - `Lead_Funnel_Score` (2,500 rows)
   - `Data_Quality_Audit` (12 rows)

Alternatively, upload the five standalone CSV files (`data/processed/looker_*.csv`) directly via the Looker Studio **File Upload** connector or load them into **Google BigQuery**.

## 2. Connect data sources in Looker Studio

1. Go to [Looker Studio](https://lookerstudio.google.com/) and create a **Blank Report**.
2. Add **Google Sheets** as a connector and attach all five tabs from your saved spreadsheet as separate data sources in the report.
3. Verify field types on each source:
   - Dates (`contract_start`, `start_date`, `end_date`, `month_date`, `created_date`): `Date (YYYY-MM-DD)`
   - Currency (`monthly_budget_idr`, `total_spend_idr`, `total_revenue_idr`, `actual_spend_idr`, `cpl_idr`, `revenue_idr`): `Currency (IDR)`
   - Ratios (`roas`, `ctr_pct`, `conversion_rate_pct`): `Number` or `Percent`

## 3. Calculated fields to add

Create these calculated fields in Looker Studio so KPI scorecards aggregate accurately when filters change:

**On `Executive_Client_Health`:**
- `Active Clients`: `COUNT_DISTINCT(CASE WHEN contract_status = "active" THEN client_id ELSE NULL END)`
- `Client Retention Rate`: `COUNT_DISTINCT(CASE WHEN contract_status = "active" THEN client_id ELSE NULL END) / COUNT_DISTINCT(client_id)`
- `Portfolio ROAS`: `SUM(total_revenue_idr) / SUM(total_spend_idr)`

**On `Campaign_Channel_Perf`:**
- `Blended ROAS`: `SUM(total_revenue_idr) / SUM(actual_spend_idr)`
- `Blended CPL`: `SUM(actual_spend_idr) / SUM(total_leads)`
- `Channel Conversion Rate`: `SUM(converted_leads) / SUM(total_leads)`

**On `Lead_Funnel_Score`:**
- `Lead Conversion Rate`: `SUM(is_converted) / COUNT_DISTINCT(lead_id)`
- `Unattributed Share`: `COUNT_DISTINCT(CASE WHEN attribution_status = "Unattributed" THEN lead_id ELSE NULL END) / COUNT_DISTINCT(lead_id)`

## 4. Dashboard layout (2 pages)

### Page 1: Business, Account Health & After-Sales Retention
- **Top filter bar:** `industry`, `city`, `contract_status`, `account_manager` (from `Executive_Client_Health`), plus Date Range Control on `month_date` (from `Monthly_Trend`).
- **KPI scorecard row:**
  1. Active Clients (`38` of `50`)
  2. Client Retention Rate (`76.0%`)
  3. Total Monthly Retainer Budget (`Rp 2,719,000,000`)
  4. Total Campaign Spend (`Rp 13,155,771,413`)
  5. Portfolio ROAS (`0.15x`)
- **Charts:**
  - Stacked bar chart (`Executive_Client_Health`): `industry` on X-axis, `monthly_budget_idr` as metric, `contract_status` as breakdown dimension.
  - Bar chart (`Executive_Client_Health`): `city` vs `COUNT_DISTINCT(client_id)` to show Jakarta concentration (33 of 50 clients).
  - Combo line/bar chart (`Monthly_Trend`): `month_date` on X-axis, `total_spend_idr` (bars) vs `total_revenue_idr` (line).
  - Table (`Executive_Client_Health`): `company_name`, `industry`, `account_manager`, `contract_status`, `monthly_budget_idr`, `total_spend_idr`, `total_revenue_idr`, `roas`, `retention_segment`, sorted by `monthly_budget_idr` descending with conditional formatting on `contract_status`.

### Page 2: Marketing Performance, Sales Funnel & Data Quality
- **Top filter bar:** `clean_channel`, `objective`, `industry`, `account_manager`, and Date Range Control.
- **KPI scorecard row:**
  1. Total Leads (`2,500`)
  2. Sales Conversion Rate (`20.52%`)
  3. Average CPL (`Rp 5,262,309`)
  4. Missing Attribution Rate (`20.40%`)
  5. Profitable Campaigns (`27` of `500`)
- **Charts:**
  - Funnel or horizontal bar chart (`Lead_Funnel_Score`): `lead_status` sorted by `funnel_stage_order` ascending (`new`, `contacted`, `qualified`, `converted`, `lost`).
  - Combo chart (`Campaign_Channel_Perf`): `clean_channel` on X-axis, `Blended CPL` (bars) vs `Blended ROAS` (line).
  - Table (`Campaign_Channel_Perf`): Top 10 campaigns by `roas` showing `campaign_name`, `company_name`, `clean_channel`, `objective`, `actual_spend_idr`, `total_revenue_idr`, and `roas`.
  - Column chart (`Lead_Funnel_Score`): `lead_score_bucket` vs `Lead Conversion Rate` to inspect lead score reliability.
  - Compact scorecard table (`Data_Quality_Audit`): `table_name`, `issue_type`, `affected_rows`, `affected_pct`, `severity`.

## 5. Share public link for portfolio
1. Click **Share > Manage access > Link sharing** and set to **Anyone on the internet can view**.
2. Copy the public URL and replace the placeholder link in `README.md`.
