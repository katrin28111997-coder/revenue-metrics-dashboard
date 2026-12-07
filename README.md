# Revenue Metrics Dashboard | SQL + Tableau

Revenue analytics dashboard for a mobile gaming product (March–December 2022).
It helps a product manager see how much the product earns and **why revenue changes month to month**.

**[View the interactive dashboard on Tableau Public](https://public.tableau.com/app/profile/kateryna.khadzhalova/viz/RevenueMetricsDashboard1_0/RevenueMetricsDashboard)**

![Dashboard preview](dashboard.png)

## Business questions

- How much does the product earn, and how is revenue trending?
- What drives revenue changes: new users, upgrades, downgrades or churn?
- How many paying users do we lose and win back each month?
- Which user segments bring the most revenue?

## Data

Two tables from a PostgreSQL database (schema `project`):

| Table | Columns |
|---|---|
| `games_payments` | user_id, game_name, payment_date, revenue_amount_usd |
| `games_paid_users` | user_id, game_name, language, has_older_device_model, age |

## Approach

**1. SQL (PostgreSQL)** — [`revenue_metrics.sql`](revenue_metrics.sql)

The query builds a user-month dataset in three CTEs:

1. `monthly_revenue` — monthly revenue per user (`DATE_TRUNC` + `SUM`)
2. `revenue_lag_lead` — previous and next paid months and previous month revenue (`LAG` / `LEAD` window functions)
3. `revenue_metrics` — flags and amounts for New, Expansion, Contraction, Churn and Back from Churn

User attributes (language, age, device) are joined at the end to enable dashboard filters.

**2. Tableau**

Aggregated metrics, month-over-month changes and table calculations (`LOOKUP`, `WINDOW_AVG`).
Churn is shifted to the month in which the user is actually lost: a user who stops paying in November is counted as churned in December.

## Metrics

| Metric | Definition |
|---|---|
| MRR | Total revenue for the calendar month |
| Paid Users | Unique paying users in the month |
| ARPPU | MRR / Paid Users |
| New Paid Users, New MRR | Users in their first paid month and their revenue |
| Churned Users, Churned Revenue | Users who did not pay in the next month and their previous-month revenue |
| Churn Rate | Churned Users / Paid Users of the previous month |
| Revenue Churn Rate | Churned Revenue / MRR of the previous month |
| Expansion MRR | Revenue increase from users who paid more than last month |
| Contraction MRR | Revenue decrease from users who paid less than last month |
| LT | 1 / average Churn Rate (months) |
| LTV | LT × average ARPPU |

## Dashboard

- KPI cards with month-over-month changes
- MRR and Paid Users dynamics
- Churn Rate and Revenue Churn Rate
- Revenue change factors: New, Expansion, Back from Churn, Contraction, Churn
- Paid users change factors: New, Back from Churn, Churned
- MRR by language
- Filters: date, language, age

## Key insights

- **MRR grew 5.7×** from March to December 2022 ($1.5K → $8.4K), driven by new and returning users.
- **Churn is the main risk.** Churn Rate rose from ~26% in spring to 36% in November; that month losses exceeded growth for the first time and MRR fell by $919.
- **Expansion and Contraction almost offset each other** (~$13.7K vs ~$13.2K over the period), so growth came from acquisition, not from existing users paying more.
- **Ukrainian-speaking users bring ~65% of revenue.**

**Recommendation:** focus on retention. Returning users are already growing (up to 33 per month), so win-back campaigns are a promising lever.

## Tools

PostgreSQL · DBeaver · Tableau Public
