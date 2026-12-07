-- Project 2. Revenue metrics
-- Result: one row = one user (game) for one payment month.
-- All metrics (MRR, New, Churn, Expansion, Contraction, Back from Churn) are aggregated in Tableau.
WITH monthly_revenue AS (
    -- 1. Monthly revenue per user
    SELECT
        DATE_TRUNC('month', gp.payment_date)::date AS payment_month,
        gp.user_id,
        gp.game_name,
        SUM(gp.revenue_amount_usd)               AS total_revenue
    FROM project.games_payments gp
    GROUP BY 1, 2, 3
),
revenue_lag_lead AS (
    -- 2. Adjacent calendar months + actual previous/next paid months
    SELECT
        mr.*,
        (mr.payment_month - INTERVAL '1 month')::date AS previous_calendar_month,
        (mr.payment_month + INTERVAL '1 month')::date AS next_calendar_month,
        LAG(mr.payment_month)  OVER w AS previous_paid_month,
        LEAD(mr.payment_month) OVER w AS next_paid_month,
        LAG(mr.total_revenue)  OVER w AS previous_paid_month_revenue
    FROM monthly_revenue mr
    WINDOW w AS (PARTITION BY mr.user_id, mr.game_name ORDER BY mr.payment_month)
),
revenue_metrics AS (
    -- 3. All revenue metrics at user-month level
    SELECT
        payment_month,
        user_id,
        game_name,
        total_revenue,
        -- New: user's first paid month
        CASE WHEN previous_paid_month IS NULL THEN total_revenue END AS new_mrr,
        CASE WHEN previous_paid_month IS NULL THEN 1 END             AS new_paid_user,
        -- Back from churn: paid before, but skipped the previous month
        CASE WHEN previous_paid_month IS NOT NULL
              AND previous_paid_month <> previous_calendar_month
             THEN total_revenue END                                   AS back_from_churn_revenue,
        CASE WHEN previous_paid_month IS NOT NULL
              AND previous_paid_month <> previous_calendar_month
             THEN 1 END                                               AS back_from_churn_user,
        -- Expansion / Contraction: paid in the previous month too, but the amount changed
        CASE WHEN previous_paid_month = previous_calendar_month
              AND total_revenue > previous_paid_month_revenue
             THEN total_revenue - previous_paid_month_revenue END     AS expansion_mrr,
        CASE WHEN previous_paid_month = previous_calendar_month
              AND total_revenue < previous_paid_month_revenue
             THEN total_revenue - previous_paid_month_revenue END     AS contraction_mrr,  -- negative value
        -- Churn: no payment in the next calendar month.
        -- The loss belongs to the NEXT month, hence the separate churn_month field.
        CASE WHEN next_paid_month IS NULL
               OR next_paid_month <> next_calendar_month
             THEN next_calendar_month END                             AS churn_month,
        CASE WHEN next_paid_month IS NULL
               OR next_paid_month <> next_calendar_month
             THEN 1 END                                               AS churned_user,
        CASE WHEN next_paid_month IS NULL
               OR next_paid_month <> next_calendar_month
             THEN total_revenue END                                   AS churned_revenue
    FROM revenue_lag_lead
)
-- 4. Add user attributes for filters (language, age, device)
SELECT
    rm.*,
    gpu.language,
    gpu.age,
    gpu.has_older_device_model
FROM revenue_metrics rm
LEFT JOIN project.games_paid_users gpu
       ON rm.user_id   = gpu.user_id
      AND rm.game_name = gpu.game_name
ORDER BY rm.user_id, rm.payment_month;
