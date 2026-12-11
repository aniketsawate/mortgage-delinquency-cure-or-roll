-- 08_roll_rates.sql

SET work_mem = '256MB';

DROP TABLE IF EXISTS mart.monthly_status;

CREATE TABLE mart.monthly_status AS
SELECT
    month,
    COUNT(*) FILTER (WHERE d.state_group = 'Active')                    AS active_loans,
    COUNT(*) FILTER (WHERE s.state = 'Current')                         AS current_loans,
    COUNT(*) FILTER (WHERE s.state = '30 days')                         AS late_30,
    COUNT(*) FILTER (WHERE s.state = '60 days')                         AS late_60,
    COUNT(*) FILTER (WHERE s.state IN ('90 days', '120+ days', 'Home taken'))
                                                                        AS late_90_plus,
    COUNT(*) FILTER (WHERE d.state_group = 'Active' AND s.pause_month)  AS in_pause,
    COUNT(*) FILTER (WHERE s.state = '30 days'
                       AND s.prev_state = 'Current')                    AS newly_late,
    COUNT(*) FILTER (WHERE s.state = 'Paid off')                        AS paid_off,
    SUM(s.balance) FILTER (WHERE d.state_group = 'Active')              AS active_balance
FROM mart.loan_month_states s
JOIN mart.dim_state d ON d.state = s.state
GROUP BY month
ORDER BY month;

DROP TABLE IF EXISTS mart.roll_matrix;

CREATE TABLE mart.roll_matrix AS
SELECT
    CASE
        WHEN s.month <  DATE '2020-03-01' THEN '1 Before COVID (to Feb 2020)'
        WHEN s.month <  DATE '2022-01-01' THEN '2 COVID years (Mar 2020 to Dec 2021)'
        ELSE                                   '3 After COVID (Jan 2022 to Mar 2026)'
    END                                              AS period,
    s.prev_state                                     AS from_state,
    s.state                                          AS to_state,
    (s.pause_month OR COALESCE(s.prev_pause_month, FALSE))
                                                     AS pause_related,
    COUNT(*)                                         AS loans
FROM mart.loan_month_states s
WHERE s.prev_state IN ('Current', '30 days', '60 days', '90 days', '120+ days')
  AND s.month = s.prev_month + INTERVAL '1 month'
GROUP BY 1, 2, 3, 4;

SELECT
    r.period,
    r.from_state,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state = 'Current')    / SUM(r.loans), 2) AS to_current,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state = '30 days')    / SUM(r.loans), 2) AS to_30,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state = '60 days')    / SUM(r.loans), 2) AS to_60,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state = '90 days')    / SUM(r.loans), 2) AS to_90,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state = '120+ days')  / SUM(r.loans), 2) AS to_120_plus,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state = 'Paid off')   / SUM(r.loans), 2) AS to_paid_off,
    ROUND(100.0 * SUM(r.loans) FILTER (WHERE r.to_state NOT IN
          ('Current', '30 days', '60 days', '90 days', '120+ days', 'Paid off'))
          / SUM(r.loans), 2)                                                               AS to_other,
    SUM(r.loans)                                                                           AS loans_in_from_state
FROM mart.roll_matrix r
JOIN mart.dim_state d ON d.state = r.from_state
WHERE NOT r.pause_related
GROUP BY r.period, r.from_state, d.state_order
ORDER BY r.period, d.state_order;
