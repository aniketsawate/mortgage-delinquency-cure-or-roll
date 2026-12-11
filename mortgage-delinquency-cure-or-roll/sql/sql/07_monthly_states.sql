-- 07_monthly_states.sql

SET work_mem = '256MB';

DROP TABLE IF EXISTS mart.dim_state;

CREATE TABLE mart.dim_state (
    state        TEXT PRIMARY KEY,
    state_order  INTEGER,
    state_group  TEXT
);

INSERT INTO mart.dim_state VALUES
('Current',           0, 'Active'),
('30 days',           1, 'Active'),
('60 days',           2, 'Active'),
('90 days',           3, 'Active'),
('120+ days',         4, 'Active'),
('Home taken',        5, 'Active'),
('Unknown',           6, 'Active'),
('Paid off',          7, 'Ended'),
('Ended in default',  8, 'Ended'),
('Removed',           9, 'Ended');

DROP TABLE IF EXISTS mart.loan_month_states;

CREATE TABLE mart.loan_month_states AS
WITH s AS (
    SELECT
        m.*,
        CASE
            WHEN m.zero_balance_code = '01'                THEN 'Paid off'
            WHEN m.zero_balance_code IN ('02', '03', '09') THEN 'Ended in default'
            WHEN m.zero_balance_code IN ('15', '16', '96') THEN 'Removed'
            WHEN m.status_code = 'RA'                      THEN 'Home taken'
            WHEN m.months_behind = 0                       THEN 'Current'
            WHEN m.months_behind = 1                       THEN '30 days'
            WHEN m.months_behind = 2                       THEN '60 days'
            WHEN m.months_behind = 3                       THEN '90 days'
            WHEN m.months_behind >= 4                      THEN '120+ days'
            ELSE                                                'Unknown'
        END AS state,
        (COALESCE(m.in_payment_pause, FALSE)
         OR COALESCE(m.disaster_flag = 'Y', FALSE))       AS pause_month
    FROM stg.loan_months m
)
SELECT
    s.loan_id,
    s.month,
    s.loan_age,
    s.balance,
    s.months_behind,
    s.state,
    s.pause_month,
    s.borrower_assistance_plan,
    s.payment_deferral_flag,
    s.modification_flag,
    s.current_ltv,
    LAG(s.state)        OVER w  AS prev_state,
    LAG(s.month)        OVER w  AS prev_month,
    LAG(s.pause_month)  OVER w  AS prev_pause_month,
    LEAD(s.pause_month) OVER w  AS next_pause_month,
    COUNT(*) FILTER (WHERE s.months_behind >= 1) OVER (
        w RANGE BETWEEN INTERVAL '12 months' PRECEDING
                    AND INTERVAL '1 month'   PRECEDING
    )                           AS late_months_prev12,
    COUNT(*) FILTER (WHERE s.months_behind >= 1) OVER (
        w ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
    )                           AS late_months_before
FROM s
WINDOW w AS (PARTITION BY s.loan_id ORDER BY s.month);

CREATE INDEX idx_states_loan_month ON mart.loan_month_states (loan_id, month);
ANALYZE mart.loan_month_states;
