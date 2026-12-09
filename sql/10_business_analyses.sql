-- Ten core queries covering Business Consulting, Marketing, Sales, and After-Sales.

-- 01_client_map_by_industry
SELECT
    industry,
    COUNT(*) AS total_clients,
    SUM(CASE WHEN contract_status = 'active' THEN 1 ELSE 0 END) AS active_clients,
    SUM(CASE WHEN contract_status = 'paused' THEN 1 ELSE 0 END) AS paused_clients,
    SUM(CASE WHEN contract_status = 'terminated' THEN 1 ELSE 0 END) AS terminated_clients,
    ROUND(SUM(monthly_budget_idr), 0) AS total_monthly_budget_idr,
    ROUND(AVG(monthly_budget_idr), 0) AS avg_monthly_budget_idr
FROM mart_executive_client_health
GROUP BY industry
ORDER BY total_monthly_budget_idr DESC;

-- 01b_client_city_distribution
SELECT
    city,
    COUNT(*) AS total_clients,
    SUM(CASE WHEN contract_status = 'active' THEN 1 ELSE 0 END) AS active_clients,
    ROUND(SUM(monthly_budget_idr), 0) AS total_monthly_budget_idr
FROM mart_executive_client_health
GROUP BY city
ORDER BY total_clients DESC, total_monthly_budget_idr DESC;

-- 02_lead_funnel_dropoff
SELECT
    lead_status,
    funnel_stage_order,
    COUNT(*) AS total_leads,
    ROUND((CAST(COUNT(*) AS REAL) / (SELECT COUNT(*) FROM mart_lead_funnel_score)) * 100.0, 2) AS pct_of_total
FROM mart_lead_funnel_score
GROUP BY lead_status, funnel_stage_order
ORDER BY funnel_stage_order;

-- 03_monthly_spend_revenue_trend
SELECT
    month_date,
    total_spend_idr,
    total_leads,
    total_conversions,
    total_revenue_idr,
    roas,
    cpl_idr
FROM mart_monthly_trend
ORDER BY month_date;

-- 04a_channel_before_cleaning
SELECT
    raw_channel,
    COUNT(*) AS total_campaigns,
    ROUND(SUM(actual_spend_idr), 0) AS total_spend_idr,
    SUM(clicks) AS total_clicks,
    SUM(total_leads) AS total_leads,
    ROUND(SUM(total_revenue_idr), 0) AS total_revenue_idr
FROM mart_campaign_channel_performance
GROUP BY raw_channel
ORDER BY total_spend_idr DESC;

-- 04b_channel_after_cleaning
SELECT
    clean_channel,
    COUNT(*) AS total_campaigns,
    ROUND(SUM(actual_spend_idr), 0) AS total_spend_idr,
    SUM(impressions) AS total_impressions,
    SUM(clicks) AS total_clicks,
    ROUND(CASE WHEN SUM(impressions) > 0 THEN (CAST(SUM(clicks) AS REAL) / SUM(impressions)) * 100.0 ELSE 0 END, 2) AS ctr_pct,
    ROUND(CASE WHEN SUM(clicks) > 0 THEN SUM(actual_spend_idr) / SUM(clicks) ELSE 0 END, 0) AS cpc_idr,
    SUM(total_leads) AS total_leads,
    SUM(converted_leads) AS converted_leads,
    ROUND(SUM(total_revenue_idr), 0) AS total_revenue_idr,
    ROUND(CASE WHEN SUM(actual_spend_idr) > 0 THEN SUM(total_revenue_idr) / SUM(actual_spend_idr) ELSE 0 END, 4) AS roas
FROM mart_campaign_channel_performance
GROUP BY clean_channel
ORDER BY total_spend_idr DESC;

-- 05_campaign_roas_top_and_summary
SELECT
    campaign_id,
    company_name,
    campaign_name,
    clean_channel,
    objective,
    ROUND(actual_spend_idr, 0) AS actual_spend_idr,
    ROUND(total_revenue_idr, 0) AS total_revenue_idr,
    roas,
    profitability_status
FROM mart_campaign_channel_performance
ORDER BY roas DESC
LIMIT 15;

-- 06_cpl_and_conversion_by_channel
SELECT
    clean_channel,
    ROUND(SUM(actual_spend_idr), 0) AS total_spend_idr,
    SUM(total_leads) AS total_leads,
    SUM(converted_leads) AS converted_leads,
    ROUND(CASE WHEN SUM(total_leads) > 0 THEN SUM(actual_spend_idr) / SUM(total_leads) ELSE 0 END, 0) AS cpl_idr,
    ROUND(CASE WHEN SUM(total_leads) > 0 THEN (CAST(SUM(converted_leads) AS REAL) / SUM(total_leads)) * 100.0 ELSE 0 END, 2) AS conversion_rate_pct
FROM mart_campaign_channel_performance
GROUP BY clean_channel
ORDER BY cpl_idr ASC;

-- 07_utm_attribution_audit
SELECT
    attribution_status,
    COUNT(*) AS total_leads,
    ROUND((CAST(COUNT(*) AS REAL) / (SELECT COUNT(*) FROM mart_lead_funnel_score)) * 100.0, 2) AS pct_of_leads,
    SUM(is_converted) AS converted_leads,
    ROUND(SUM(revenue_idr), 0) AS attributed_revenue_idr
FROM mart_lead_funnel_score
GROUP BY attribution_status;

-- 08_client_roi_and_retention
SELECT
    client_id,
    company_name,
    industry,
    account_manager,
    contract_status,
    ROUND(monthly_budget_idr, 0) AS monthly_budget_idr,
    ROUND(total_spend_idr, 0) AS total_spend_idr,
    ROUND(total_revenue_idr, 0) AS total_revenue_idr,
    roas,
    retention_segment
FROM mart_executive_client_health
ORDER BY roas DESC;

-- 09_lead_score_predictive_check
SELECT
    lead_score_bucket,
    COUNT(*) AS total_leads,
    SUM(is_converted) AS converted_leads,
    ROUND((CAST(SUM(is_converted) AS REAL) / COUNT(*)) * 100.0, 2) AS conversion_rate_pct,
    ROUND(AVG(lead_score), 2) AS avg_score,
    ROUND(SUM(revenue_idr), 0) AS total_revenue_idr
FROM mart_lead_funnel_score
GROUP BY lead_score_bucket
ORDER BY lead_score_bucket;

-- 10_marketing_data_quality_audit
SELECT
    table_name,
    issue_type,
    affected_rows,
    total_rows,
    affected_pct,
    severity,
    business_impact
FROM mart_data_quality_audit
ORDER BY
    CASE severity WHEN 'High' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END,
    affected_pct DESC;
