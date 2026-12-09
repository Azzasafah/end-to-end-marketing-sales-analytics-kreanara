# Kreanara Digital Agency: Business, Marketing, Sales & After-Sales Analytics Report

This report summarizes the findings from the `kreanara_etl` pipeline across five agency tables covering 50 clients, 500 campaigns, 3,000 daily ad spend logs, 2,500 leads, and 400 recorded conversions (January 2022 to March 2025).

## 1. Executive Summary

Kreanara manages Rp 2.72 billion in total monthly client budgets across 50 accounts, with 38 active clients (76.0% retention), 7 paused accounts, and 5 terminated accounts. Total logged campaign spend across the period is Rp 13.16 billion against Rp 1.94 billion in recorded conversion revenue (blended ROAS of 0.15x).

Three commercial issues stand out from the data:
1. **High-value client churn risk in FMCG and Property:** 7 paused clients represent Rp 468 million in monthly retainer budget at risk, including PT Sentosa Sejahtera (Rp 100M/month) and PT Properti Global (Rp 96M/month).
2. **Broken tracking hides real performance:** 16.6% of campaigns (83 of 500) mislabel Instagram as `IG` or lowercase `instagram`, 20.4% of leads (510 of 2,500) have no acquisition channel, and 24.95% of converted leads (128 of 513) have no matching revenue entry in `conversions.csv`.
3. **Unreliable sales lead scoring:** Lead conversion rates are nearly flat across the bottom three score bands (18.99% to 20.03%) and rise only slightly in the 76-100 band (23.17%), so sales reps cannot rely on the current score to prioritize follow-up.

## 2. Ten Core Business, Marketing, Sales & After-Sales Findings

### 1) Client Map: Industries Contributing the Largest Budget
Fashion E-commerce (Rp 538M/month across 8 clients) and FMCG (Rp 487M/month across 8 clients) generate the highest monthly retainer budgets, followed by Property (Rp 421M/month) and F&B (Rp 402M/month).

| Industry | Total Clients | Active | Paused | Terminated | Total Monthly Budget (IDR) | Avg Monthly Budget (IDR) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Fashion E-commerce | 8 | 7 | 1 | 0 | 538,000,000 | 67,250,000 |
| FMCG | 8 | 4 | 2 | 2 | 487,000,000 | 60,875,000 |
| Property | 7 | 5 | 2 | 0 | 421,000,000 | 60,142,857 |
| F&B | 8 | 6 | 0 | 2 | 402,000,000 | 50,250,000 |
| Fintech | 6 | 6 | 0 | 0 | 372,000,000 | 62,000,000 |
| Other | 3 | 2 | 1 | 0 | 227,000,000 | 75,666,667 |
| Healthcare | 5 | 4 | 0 | 1 | 154,000,000 | 30,800,000 |
| Education | 5 | 4 | 1 | 0 | 118,000,000 | 23,600,000 |

- **Retention risk:** FMCG has the weakest retention (only 4 of 8 clients active; 2 paused, 2 terminated). Fintech is the most stable vertical (6 of 6 active).
- **Geographic concentration:** 33 of 50 clients (66%) and Rp 1.68 billion (61.7% of monthly budget) sit in Jakarta, followed by Surabaya (7 clients, Rp 425M) and Bandung (5 clients, Rp 319M). Semarang, Makassar, and Medan combine for only 5 clients.

### 2) Lead Funnel: Where Prospects Stall
Across 2,500 leads, pipeline distribution is:
- `new`: 503 leads (20.12%)
- `contacted`: 600 leads (24.00%)
- `qualified`: 647 leads (25.88%)
- `converted`: 513 leads (20.52%)
- `lost`: 237 leads (9.48%)

A combined 45.88% of all leads remain stuck in `qualified` (647) or `contacted` (600) without closing or being disqualified. For Sales, the primary bottleneck is moving qualified prospects into closed deals rather than top-of-funnel lead volume.

### 3) Monthly Spend Trend: Peak Agency Activity
Monthly ad spend peaks around mid-year and year-end promotional windows (June 2022 at Rp 278.4M, December 2022 at Rp 273.3M, September 2023 at Rp 268.5M, and June 2024 at Rp 272.7M). Highest monthly ROAS occurred in October 2023 (0.55x on Rp 166.3M spend and Rp 91.6M revenue) and August 2022 (0.51x), showing that higher spend alone did not yield higher efficiency.

### 4) Channel Performance: Before vs After Standardization
Before cleaning, Instagram was split across three separate labels (`Instagram`: 116 campaigns, `IG`: 53 campaigns, `instagram`: 30 campaigns). Standardizing with SQL `CASE WHEN` and `REPLACE` consolidates Instagram into 199 campaigns (Rp 5.39B spend, 39.8% of total agency spend).

| Clean Channel | Campaigns | Total Spend (IDR) | CTR (%) | CPC (IDR) | Total Leads | Converted Leads | Revenue (IDR) | ROAS |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Instagram | 199 | 5,391,541,710 | 1.76 | 2,460 | 972 | 193 | 733,774,407 | 0.1361 |
| YouTube | 73 | 1,927,863,387 | 1.79 | 2,443 | 426 | 93 | 331,764,786 | 0.1721 |
| Facebook | 59 | 1,619,022,425 | 1.75 | 2,615 | 249 | 48 | 158,754,258 | 0.0981 |
| Google | 60 | 1,495,418,088 | 1.74 | 2,530 | 273 | 59 | 275,107,700 | 0.1840 |
| TikTok | 55 | 1,421,230,874 | 1.76 | 2,333 | 220 | 51 | 217,206,500 | 0.1528 |
| LinkedIn | 54 | 1,300,694,929 | 1.80 | 2,014 | 360 | 69 | 219,335,972 | 0.1686 |

Google delivers the highest blended ROAS (0.184x), followed by YouTube (0.172x) and LinkedIn (0.169x). Facebook ranks lowest across ROAS (0.098x) and CPC (Rp 2,615).

### 5) Campaign ROAS: Profitable vs Loss-Making Campaigns
Out of 500 campaigns:
- **27 campaigns** reached breakeven or profit (`ROAS >= 1.0`).
- **168 campaigns** generated revenue below spend (`0 < ROAS < 1.0`).
- **305 campaigns** logged zero conversion revenue.

Top three campaigns by ROAS:
1. `CAM0071` (PT Trend Nusantara, TikTok, `lead_gen`): ROAS **3.54x** (Rp 36.1M revenue on Rp 10.2M spend)
2. `CAM0306` (PT Medis Sejahtera, LinkedIn, `conversions`): ROAS **2.98x** (Rp 18.7M revenue on Rp 6.3M spend)
3. `CAM0169` (PT Dana Indonesia, YouTube, `lead_gen`): ROAS **2.60x** (Rp 11.7M revenue on Rp 4.5M spend)

Notice that every top-15 profitable campaign had a `lead_gen` or `conversions` objective and moderate budgets (Rp 4.5M to Rp 17.7M), rather than broad awareness campaigns.

### 6) Cost per Lead (CPL) vs Lead Quality
- **LinkedIn** achieves the lowest CPL (Rp 3,613,041) with a 19.17% conversion rate.
- **YouTube** offers the best balance of cost and closing rate (CPL Rp 4,525,501 and 21.83% conversion rate).
- **TikTok** converts at the highest rate (23.18%) despite a higher CPL (Rp 6,460,140).
- **Facebook** has the highest CPL (Rp 6,502,098) paired with a below-average conversion rate (19.28%).

### 7) UTM & Attribution Audit
510 of 2,500 leads (20.40%) have a blank `acquisition_channel`. Those unattributed leads include 96 converted deals worth **Rp 381,231,001** in revenue (19.7% of total recorded revenue), creating a substantial blind spot for marketing budget allocation.

### 8) Client ROI & Account Manager Retention View
- Top client by ROAS is **PT Rasa Digital** (F&B, active, managed by Dewi Lestari) at 0.91x ROAS on Rp 45.5M spend, making it a strong candidate for case-study positioning and account expansion.
- At the opposite end, **PT Finansial Mandiri** (Fintech, active, Rp 74M monthly budget) spent Rp 325.6M with Rp 0 recorded revenue, requiring immediate campaign and tracking intervention.
- Among Account Managers, **Maya Permana** manages the largest portfolio (Rp 632M/month across 9 clients) and carries 3 paused accounts, while **Sari Halim** lost 2 of 3 accounts to termination.

### 9) Lead Score Validation
Conversion rates across score quartiles:
- `0-25` (Low): 20.03% conversion rate (126 of 629 leads)
- `26-50` (Medium-Low): 19.70% conversion rate (118 of 599 leads)
- `51-75` (Medium-High): 18.99% conversion rate (117 of 616 leads)
- `76-100` (High): 23.17% conversion rate (152 of 656 leads)

The current lead score is weak: a score of 51-75 converts slightly worse than 0-25. Only scores above 75 show a modest 3-percentage-point lift.

### 10) Marketing Data Quality Audit Summary
Six concrete defects were flagged by `scripts/validate.py`:
1. **High:** 510 leads (20.40%) missing `acquisition_channel` (UTM blind spot).
2. **High:** 83 campaigns (16.60%) using non-standard channel names (`IG`, `instagram`).
3. **Medium:** 500 of 500 campaigns show a spend reconciliation gap (> Rp 1,000) between `campaigns.actual_spend_idr` and summed `ad_spend.spend_idr`.
4. **Medium:** 128 of 513 converted leads (24.95%) have no matching row in `conversions.csv`, which understates true agency ROAS.
5. **Medium:** 120 of 500 campaigns (24.00%) exceeded their allocated `budget_idr`.
6. **Medium:** 313 of 3,000 daily `ad_spend` rows (10.43%) have null `conversions`.

No primary key duplicates or impossible conversion dates (`conversion_date < created_date`) were detected.

## 3. Action Plan Across Four Commercial Pillars

1. **Business Consulting (Portfolio & Governance):**
   - Prioritize new acquisition in Fintech (100% active retention, Rp 62M average retainer) and Fashion E-commerce (87.5% active, Rp 67.3M average retainer), while expanding outside Jakarta into Surabaya and Bandung where active retention is strong (10 of 12 active).
   - Enforce a mandatory channel dropdown and UTM validation rule across campaign setup and CRM forms, plus a weekly reconciliation check between `leads` (`converted`) and `conversions` so closed revenue is never dropped.

2. **Marketing (Budget Reallocation & Pacing):**
   - Shift spend away from underperforming Facebook campaigns (0.098x ROAS, highest CPL) toward Google (0.184x ROAS), YouTube (0.172x ROAS, Rp 4.53M CPL), and LinkedIn (Rp 3.61M CPL).
   - Cap budget pacing alerts at 90% utilization to stop the 24% campaign over-budget rate, and replicate the `lead_gen` / `conversions` playbook used by the 27 profitable campaigns.

3. **Sales (Funnel Velocity & Lead Qualification):**
   - Audit the 647 leads sitting in `qualified` and 600 in `contacted` with a 48-hour follow-up SLA to unblock conversion velocity.
   - Rebuild the `lead_score` model using real conversion predictors (industry, channel, and campaign objective) because the existing 0-75 score range does not differentiate buyers from non-buyers.

4. **After-Sales & Client Retention (Account Rescue & Expansion):**
   - Run immediate recovery reviews for the 7 paused accounts (starting with PT Sentosa Sejahtera at Rp 100M/month, PT Properti Global at Rp 96M/month, PT Fashion Bersama at Rp 89M/month, and PT Estat Prima at Rp 87M/month) and audit PT Finansial Mandiri's zero-revenue tracking.
   - Rebalance account load for Maya Permana (9 accounts, 3 paused) and review onboarding/QBR cadence in FMCG where half the accounts are paused or terminated.
