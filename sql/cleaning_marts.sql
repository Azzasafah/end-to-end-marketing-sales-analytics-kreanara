-- Clean and standardize raw tables, then build Looker-ready marts.

DROP TABLE IF EXISTS clean_campaigns;
CREATE TABLE clean_campaigns AS
SELECT
    campaign_id,
    client_id,
    TRIM(campaign_name) AS campaign_name,
    TRIM(channel) AS raw_channel,
    CASE
        WHEN LOWER(REPLACE(TRIM(COALESCE(channel, '')), ' ', '')) IN ('ig', 'instagram') THEN 'Instagram'
        WHEN LOWER(REPLACE(TRIM(COALESCE(channel, '')), ' ', '')) IN ('fb', 'facebook') THEN 'Facebook'
        WHEN LOWER(REPLACE(TRIM(COALESCE(channel, '')), ' ', '')) = 'tiktok' THEN 'TikTok'
        WHEN LOWER(REPLACE(TRIM(COALESCE(channel, '')), ' ', '')) = 'youtube' THEN 'YouTube'
        WHEN LOWER(REPLACE(TRIM(COALESCE(channel, '')), ' ', '')) = 'google' THEN 'Google'
        WHEN LOWER(REPLACE(TRIM(COALESCE(channel, '')), ' ', '')) = 'linkedin' THEN 'LinkedIn'
        WHEN TRIM(COALESCE(channel, '')) = '' THEN 'Unknown / Unattributed'
        ELSE TRIM(channel)
    END AS clean_channel,
    start_date,
    end_date,
    CAST(budget_idr AS REAL) AS budget_idr,
    CAST(actual_spend_idr AS REAL) AS actual_spend_idr,
    ROUND(
        CASE WHEN CAST(budget_idr AS REAL) > 0
            THEN (CAST(actual_spend_idr AS REAL) / CAST(budget_idr AS REAL)) * 100.0
            ELSE 0.0
        END, 2
    ) AS budget_utilization_pct,
    CASE WHEN CAST(actual_spend_idr AS REAL) > CAST(budget_idr AS REAL) THEN 1 ELSE 0 END AS is_over_budget,
    LOWER(TRIM(objective)) AS objective,
    LOWER(TRIM(status)) AS status
FROM raw_campaigns;

DROP TABLE IF EXISTS clean_ad_spend;
CREATE TABLE clean_ad_spend AS
SELECT
    spend_id,
    campaign_id,
    spend_date,
    SUBSTR(spend_date, 1, 7) || '-01' AS spend_month,
    CAST(COALESCE(impressions, 0) AS INTEGER) AS impressions,
    CAST(COALESCE(clicks, 0) AS INTEGER) AS clicks,
    CAST(COALESCE(conversions, 0) AS INTEGER) AS conversions,
    CASE WHEN conversions IS NULL THEN 1 ELSE 0 END AS is_conversion_missing,
    CAST(COALESCE(spend_idr, 0) AS REAL) AS spend_idr,
    CAST(COALESCE(cpm, 0) AS REAL) AS cpm,
    CAST(COALESCE(cpc, 0) AS REAL) AS cpc,
    CAST(COALESCE(ctr, 0) AS REAL) AS ctr
FROM raw_ad_spend;

DROP TABLE IF EXISTS clean_leads;
CREATE TABLE clean_leads AS
SELECT
    lead_id,
    campaign_id,
    client_id,
    created_date,
    SUBSTR(created_date, 1, 7) || '-01' AS created_month,
    LOWER(TRIM(status)) AS status,
    CASE LOWER(TRIM(status))
        WHEN 'new' THEN 1
        WHEN 'contacted' THEN 2
        WHEN 'qualified' THEN 3
        WHEN 'converted' THEN 4
        WHEN 'lost' THEN 5
        ELSE 99
    END AS funnel_stage_order,
    CAST(COALESCE(lead_score, 0) AS INTEGER) AS lead_score,
    CASE
        WHEN CAST(COALESCE(lead_score, 0) AS INTEGER) <= 25 THEN '01. Low (0-25)'
        WHEN CAST(COALESCE(lead_score, 0) AS INTEGER) <= 50 THEN '02. Medium-Low (26-50)'
        WHEN CAST(COALESCE(lead_score, 0) AS INTEGER) <= 75 THEN '03. Medium-High (51-75)'
        ELSE '04. High (76-100)'
    END AS lead_score_bucket,
    COALESCE(NULLIF(TRIM(city), ''), 'Unknown') AS city,
    TRIM(COALESCE(acquisition_channel, '')) AS raw_acquisition_channel,
    CASE
        WHEN TRIM(COALESCE(acquisition_channel, '')) = '' THEN 'Unknown / Unattributed'
        WHEN LOWER(REPLACE(TRIM(acquisition_channel), ' ', '')) IN ('ig', 'instagram') THEN 'Instagram'
        WHEN LOWER(REPLACE(TRIM(acquisition_channel), ' ', '')) IN ('fb', 'facebook') THEN 'Facebook'
        WHEN LOWER(REPLACE(TRIM(acquisition_channel), ' ', '')) = 'tiktok' THEN 'TikTok'
        WHEN LOWER(REPLACE(TRIM(acquisition_channel), ' ', '')) = 'google' THEN 'Google'
        WHEN LOWER(REPLACE(TRIM(acquisition_channel), ' ', '')) = 'email' THEN 'Email'
        WHEN LOWER(REPLACE(TRIM(acquisition_channel), ' ', '')) = 'website' THEN 'Website'
        ELSE TRIM(acquisition_channel)
    END AS clean_acquisition_channel,
    CASE
        WHEN TRIM(COALESCE(acquisition_channel, '')) = '' THEN 'Unattributed'
        ELSE 'Attributed'
    END AS attribution_status
FROM raw_leads;

DROP TABLE IF EXISTS clean_conversions;
CREATE TABLE clean_conversions AS
SELECT
    conv_id,
    lead_id,
    campaign_id,
    conversion_date,
    SUBSTR(conversion_date, 1, 7) || '-01' AS conversion_month,
    LOWER(TRIM(conversion_type)) AS conversion_type,
    CAST(COALESCE(revenue_idr, 0) AS REAL) AS revenue_idr,
    CAST(COALESCE(cac_idr, 0) AS REAL) AS cac_idr
FROM raw_conversions;

-- Mart 1: Executive client health for Business Consultant and After-Sales views.
DROP TABLE IF EXISTS mart_executive_client_health;
CREATE TABLE mart_executive_client_health AS
WITH camp_agg AS (
    SELECT
        client_id,
        COUNT(*) AS total_campaigns,
        SUM(budget_idr) AS total_campaign_budget_idr,
        SUM(actual_spend_idr) AS total_actual_spend_idr,
        SUM(is_over_budget) AS over_budget_campaigns
    FROM clean_campaigns
    GROUP BY client_id
),
lead_agg AS (
    SELECT
        client_id,
        COUNT(*) AS total_leads,
        SUM(CASE WHEN status = 'converted' THEN 1 ELSE 0 END) AS converted_leads,
        SUM(CASE WHEN status = 'lost' THEN 1 ELSE 0 END) AS lost_leads,
        SUM(CASE WHEN attribution_status = 'Unattributed' THEN 1 ELSE 0 END) AS unattributed_leads,
        ROUND(AVG(lead_score), 2) AS avg_lead_score
    FROM clean_leads
    GROUP BY client_id
),
conv_agg AS (
    SELECT
        c.client_id,
        COUNT(cv.conv_id) AS total_conversions,
        SUM(cv.revenue_idr) AS total_revenue_idr,
        ROUND(AVG(cv.cac_idr), 2) AS avg_cac_idr
    FROM clean_conversions cv
    JOIN clean_campaigns c ON cv.campaign_id = c.campaign_id
    GROUP BY c.client_id
)
SELECT
    cl.client_id,
    cl.company_name,
    cl.industry,
    cl.city,
    cl.account_manager,
    cl.contract_start,
    LOWER(TRIM(cl.contract_status)) AS contract_status,
    CAST(cl.monthly_budget_idr AS REAL) AS monthly_budget_idr,
    COALESCE(ca.total_campaigns, 0) AS total_campaigns,
    COALESCE(ca.over_budget_campaigns, 0) AS over_budget_campaigns,
    ROUND(COALESCE(ca.total_actual_spend_idr, 0), 2) AS total_spend_idr,
    COALESCE(la.total_leads, 0) AS total_leads,
    COALESCE(la.converted_leads, 0) AS converted_leads,
    COALESCE(la.lost_leads, 0) AS lost_leads,
    COALESCE(la.unattributed_leads, 0) AS unattributed_leads,
    COALESCE(la.avg_lead_score, 0) AS avg_lead_score,
    COALESCE(cv.total_conversions, 0) AS total_conversions,
    ROUND(COALESCE(cv.total_revenue_idr, 0), 2) AS total_revenue_idr,
    COALESCE(cv.avg_cac_idr, 0) AS avg_cac_idr,
    ROUND(
        CASE WHEN COALESCE(ca.total_actual_spend_idr, 0) > 0
            THEN COALESCE(cv.total_revenue_idr, 0) / ca.total_actual_spend_idr
            ELSE 0.0
        END, 4
    ) AS roas,
    ROUND(
        CASE WHEN COALESCE(ca.total_actual_spend_idr, 0) > 0
            THEN ((COALESCE(cv.total_revenue_idr, 0) - ca.total_actual_spend_idr) / ca.total_actual_spend_idr) * 100.0
            ELSE 0.0
        END, 2
    ) AS roi_pct,
    ROUND(
        CASE WHEN COALESCE(la.total_leads, 0) > 0
            THEN COALESCE(ca.total_actual_spend_idr, 0) / la.total_leads
            ELSE 0.0
        END, 2
    ) AS cpl_idr,
    ROUND(
        CASE WHEN COALESCE(la.total_leads, 0) > 0
            THEN (CAST(COALESCE(la.converted_leads, 0) AS REAL) / la.total_leads) * 100.0
            ELSE 0.0
        END, 2
    ) AS lead_conversion_rate_pct,
    CASE
        WHEN LOWER(TRIM(cl.contract_status)) = 'terminated' THEN 'Churned (Terminated)'
        WHEN LOWER(TRIM(cl.contract_status)) = 'paused' THEN 'At-Risk (Paused)'
        WHEN COALESCE(ca.total_actual_spend_idr, 0) > 0
             AND (COALESCE(cv.total_revenue_idr, 0) / ca.total_actual_spend_idr) >= 0.5 THEN 'Healthy / Upsell Candidate'
        ELSE 'Active - Needs Optimization'
    END AS retention_segment
FROM raw_clients cl
LEFT JOIN camp_agg ca ON cl.client_id = ca.client_id
LEFT JOIN lead_agg la ON cl.client_id = la.client_id
LEFT JOIN conv_agg cv ON cl.client_id = cv.client_id;

-- Mart 2: Campaign and cleaned channel performance for Marketing views.
DROP TABLE IF EXISTS mart_campaign_channel_performance;
CREATE TABLE mart_campaign_channel_performance AS
WITH spend_agg AS (
    SELECT
        campaign_id,
        SUM(impressions) AS impressions,
        SUM(clicks) AS clicks,
        SUM(conversions) AS platform_conversions,
        SUM(spend_idr) AS daily_logged_spend_idr
    FROM clean_ad_spend
    GROUP BY campaign_id
),
lead_agg AS (
    SELECT
        campaign_id,
        COUNT(*) AS total_leads,
        SUM(CASE WHEN status = 'converted' THEN 1 ELSE 0 END) AS converted_leads
    FROM clean_leads
    GROUP BY campaign_id
),
conv_agg AS (
    SELECT
        campaign_id,
        COUNT(*) AS total_conversions,
        SUM(revenue_idr) AS total_revenue_idr
    FROM clean_conversions
    GROUP BY campaign_id
)
SELECT
    c.campaign_id,
    c.client_id,
    cl.company_name,
    cl.industry,
    cl.city AS client_city,
    cl.account_manager,
    LOWER(TRIM(cl.contract_status)) AS contract_status,
    c.campaign_name,
    c.raw_channel,
    c.clean_channel,
    c.objective,
    c.status AS campaign_status,
    c.start_date,
    c.end_date,
    c.budget_idr,
    c.actual_spend_idr,
    c.budget_utilization_pct,
    c.is_over_budget,
    ROUND(COALESCE(s.daily_logged_spend_idr, 0), 2) AS daily_logged_spend_idr,
    COALESCE(s.impressions, 0) AS impressions,
    COALESCE(s.clicks, 0) AS clicks,
    ROUND(
        CASE WHEN COALESCE(s.impressions, 0) > 0
            THEN (CAST(COALESCE(s.clicks, 0) AS REAL) / s.impressions) * 100.0
            ELSE 0.0
        END, 2
    ) AS ctr_pct,
    ROUND(
        CASE WHEN COALESCE(s.clicks, 0) > 0
            THEN c.actual_spend_idr / s.clicks
            ELSE 0.0
        END, 2
    ) AS cpc_idr,
    COALESCE(l.total_leads, 0) AS total_leads,
    COALESCE(l.converted_leads, 0) AS converted_leads,
    COALESCE(cv.total_conversions, 0) AS total_conversions,
    ROUND(COALESCE(cv.total_revenue_idr, 0), 2) AS total_revenue_idr,
    ROUND(
        CASE WHEN c.actual_spend_idr > 0
            THEN COALESCE(cv.total_revenue_idr, 0) / c.actual_spend_idr
            ELSE 0.0
        END, 4
    ) AS roas,
    ROUND(
        CASE WHEN COALESCE(l.total_leads, 0) > 0
            THEN c.actual_spend_idr / l.total_leads
            ELSE 0.0
        END, 2
    ) AS cpl_idr,
    CASE
        WHEN c.actual_spend_idr > 0 AND (COALESCE(cv.total_revenue_idr, 0) / c.actual_spend_idr) >= 1.0
            THEN 'Profitable (ROAS >= 1)'
        WHEN COALESCE(cv.total_revenue_idr, 0) > 0
            THEN 'Below Breakeven (0 < ROAS < 1)'
        ELSE 'Zero Revenue'
    END AS profitability_status
FROM clean_campaigns c
JOIN raw_clients cl ON c.client_id = cl.client_id
LEFT JOIN spend_agg s ON c.campaign_id = s.campaign_id
LEFT JOIN lead_agg l ON c.campaign_id = l.campaign_id
LEFT JOIN conv_agg cv ON c.campaign_id = cv.campaign_id;

-- Mart 3: Monthly spend, leads, and revenue trend.
DROP TABLE IF EXISTS mart_monthly_trend;
CREATE TABLE mart_monthly_trend AS
WITH months AS (
    SELECT spend_month AS month_date FROM clean_ad_spend
    UNION
    SELECT created_month AS month_date FROM clean_leads
    UNION
    SELECT conversion_month AS month_date FROM clean_conversions
),
spend_m AS (
    SELECT
        spend_month AS month_date,
        SUM(spend_idr) AS total_spend_idr,
        SUM(impressions) AS total_impressions,
        SUM(clicks) AS total_clicks,
        SUM(conversions) AS platform_conversions
    FROM clean_ad_spend
    GROUP BY spend_month
),
lead_m AS (
    SELECT
        created_month AS month_date,
        COUNT(*) AS total_leads,
        SUM(CASE WHEN attribution_status = 'Unattributed' THEN 1 ELSE 0 END) AS unattributed_leads
    FROM clean_leads
    GROUP BY created_month
),
conv_m AS (
    SELECT
        conversion_month AS month_date,
        COUNT(*) AS total_conversions,
        SUM(revenue_idr) AS total_revenue_idr
    FROM clean_conversions
    GROUP BY conversion_month
)
SELECT
    m.month_date,
    ROUND(COALESCE(s.total_spend_idr, 0), 2) AS total_spend_idr,
    COALESCE(s.total_impressions, 0) AS total_impressions,
    COALESCE(s.total_clicks, 0) AS total_clicks,
    COALESCE(l.total_leads, 0) AS total_leads,
    COALESCE(l.unattributed_leads, 0) AS unattributed_leads,
    COALESCE(cv.total_conversions, 0) AS total_conversions,
    ROUND(COALESCE(cv.total_revenue_idr, 0), 2) AS total_revenue_idr,
    ROUND(
        CASE WHEN COALESCE(s.total_spend_idr, 0) > 0
            THEN COALESCE(cv.total_revenue_idr, 0) / s.total_spend_idr
            ELSE 0.0
        END, 4
    ) AS roas,
    ROUND(
        CASE WHEN COALESCE(l.total_leads, 0) > 0
            THEN COALESCE(s.total_spend_idr, 0) / l.total_leads
            ELSE 0.0
        END, 2
    ) AS cpl_idr
FROM months m
LEFT JOIN spend_m s ON m.month_date = s.month_date
LEFT JOIN lead_m l ON m.month_date = l.month_date
LEFT JOIN conv_m cv ON m.month_date = cv.month_date
ORDER BY m.month_date;

-- Mart 4: Lead funnel, attribution, and lead score validation for Sales and Marketing.
DROP TABLE IF EXISTS mart_lead_funnel_score;
CREATE TABLE mart_lead_funnel_score AS
WITH lead_rev AS (
    SELECT
        lead_id,
        COUNT(*) AS conv_count,
        SUM(revenue_idr) AS revenue_idr,
        AVG(cac_idr) AS cac_idr
    FROM clean_conversions
    GROUP BY lead_id
)
SELECT
    l.lead_id,
    l.created_date,
    l.created_month,
    l.client_id,
    cl.company_name,
    cl.industry,
    cl.account_manager,
    LOWER(TRIM(cl.contract_status)) AS contract_status,
    l.city AS lead_city,
    l.campaign_id,
    c.clean_channel AS campaign_channel,
    l.clean_acquisition_channel AS acquisition_channel,
    l.attribution_status,
    l.status AS lead_status,
    l.funnel_stage_order,
    l.lead_score,
    l.lead_score_bucket,
    CASE WHEN l.status = 'converted' THEN 1 ELSE 0 END AS is_converted,
    COALESCE(r.conv_count, 0) AS conversion_records,
    ROUND(COALESCE(r.revenue_idr, 0), 2) AS revenue_idr,
    ROUND(COALESCE(r.cac_idr, 0), 2) AS cac_idr
FROM clean_leads l
JOIN raw_clients cl ON l.client_id = cl.client_id
LEFT JOIN clean_campaigns c ON l.campaign_id = c.campaign_id
LEFT JOIN lead_rev r ON l.lead_id = r.lead_id;

-- Mart 5: Data quality scorecard table sourced from validate.py output.
DROP TABLE IF EXISTS mart_data_quality_audit;
CREATE TABLE mart_data_quality_audit AS
SELECT
    table_name,
    issue_type,
    affected_rows,
    total_rows,
    affected_pct,
    severity,
    business_impact
FROM audit_data_quality;
