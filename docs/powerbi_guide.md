# Power BI Desktop Setup Guide (Kreanara Analytics)

This guide uses the same ETL workbook (`data/processed/Kreanara_Looker_Studio_Data.xlsx`) plus the custom theme and DAX measures in `powerbi/` so you can assemble a Power BI Desktop `.pbix` file in about 15 minutes.

## 1. Load data into Power BI Desktop

1. Open **Power BI Desktop** and click **Get Data > Excel workbook**.
2. Select `data/processed/Kreanara_Looker_Studio_Data.xlsx`.
3. Check all five sheets and click **Load**:
   - `Executive_Client_Health`
   - `Campaign_Channel_Perf`
   - `Monthly_Trend`
   - `Lead_Funnel_Score`
   - `Data_Quality_Audit`

## 2. Configure model relationships

Open **Model View** and verify or create these one-to-many relationships (single direction from client/campaign dimension to fact):
- `Executive_Client_Health[client_id]` (1) -> `Campaign_Channel_Perf[client_id]` (*)
- `Executive_Client_Health[client_id]` (1) -> `Lead_Funnel_Score[client_id]` (*)
- `Campaign_Channel_Perf[campaign_id]` (1) -> `Lead_Funnel_Score[campaign_id]` (*)

Keep `Monthly_Trend` and `Data_Quality_Audit` as standalone summary tables for trend and scorecard visuals.

## 3. Apply the custom theme and DAX measures

1. Click **View > Themes > Browse for themes** and select `powerbi/kreanara_theme.json`.
2. Create an empty table named `_Measures` (**Home > Enter Data**), then add the measures from `powerbi/dax_measures.dax`.
3. Format currency measures (`IDR`) with 0 decimals, percentages (`Client Retention Rate`, `Sales Conversion Rate`, `Missing Attribution %`) with 1-2 decimals, and `Blended ROAS` with 2 decimals.

## 4. Build the two report pages

### Page 1: Business, Account Health & After-Sales Retention
- **Slicers:** `Executive_Client_Health[industry]`, `city`, `contract_status`, `account_manager`.
- **KPI cards:** `Active Clients`, `Client Retention Rate`, `Total Monthly Budget (IDR)`, `At-Risk Monthly Budget (Paused)`, `Blended ROAS`.
- **Visuals:**
  - Stacked bar chart: `industry` by `Total Monthly Budget (IDR)`, legend `contract_status`.
  - Clustered bar chart: `city` by `Total Clients`.
  - Line and clustered column chart (`Monthly_Trend`): `month_date` on X-axis, `total_spend_idr` (column) vs `total_revenue_idr` (line).
  - Table: `company_name`, `industry`, `account_manager`, `contract_status`, `monthly_budget_idr`, `total_spend_idr`, `total_revenue_idr`, `roas`, `retention_segment`.

### Page 2: Marketing Performance, Sales Funnel & Data Quality
- **Slicers:** `Campaign_Channel_Perf[clean_channel]`, `objective`, `Executive_Client_Health[industry]`.
- **KPI cards:** `Total Leads`, `Sales Conversion Rate`, `Average CPL (IDR)`, `Missing Attribution %`, `Profitable Campaigns`.
- **Visuals:**
  - Funnel chart (`Lead_Funnel_Score`): `lead_status` (sort by `funnel_stage_order`) with `Total Leads`.
  - Line and clustered column chart (`Campaign_Channel_Perf`): `clean_channel` on X-axis, `Average CPL (IDR)` (column) vs `Blended ROAS` (line).
  - Clustered column chart (`Lead_Funnel_Score`): `lead_score_bucket` vs `Sales Conversion Rate`.
  - Table (`Data_Quality_Audit`): `table_name`, `issue_type`, `affected_rows`, `affected_pct`, `severity`.

## 5. Save your workbook

Save the file locally as `powerbi/Kreanara_Analytics_Dashboard.pbix` and export screenshots for your portfolio report.
