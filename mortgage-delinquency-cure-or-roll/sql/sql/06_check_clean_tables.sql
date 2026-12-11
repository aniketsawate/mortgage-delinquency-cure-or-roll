-- 06_check_clean_tables.sql

SELECT 'loans: raw vs clean'          AS check_name,
       (SELECT COUNT(*) FROM raw.orig) AS raw_rows,
       (SELECT COUNT(*) FROM stg.loans) AS clean_rows
UNION ALL
SELECT 'monthly rows: raw vs clean',
       (SELECT COUNT(*) FROM raw.perf),
       (SELECT COUNT(*) FROM stg.loan_months)
UNION ALL
SELECT 'same loan and month twice',
       0,
       (SELECT COUNT(*) FROM (
            SELECT loan_id, month
            FROM stg.loan_months
            GROUP BY loan_id, month
            HAVING COUNT(*) > 1) AS d)
UNION ALL
SELECT 'status not a number, RA or XX',
       0,
       (SELECT COUNT(*) FROM stg.loan_months
        WHERE months_behind IS NULL AND status_code NOT IN ('RA', 'XX'));

SELECT
    COUNT(*)                                                    AS loans,
    SUM(CASE WHEN credit_score IS NULL THEN 1 ELSE 0 END)       AS no_credit_score,
    SUM(CASE WHEN ltv IS NULL          THEN 1 ELSE 0 END)       AS no_ltv,
    SUM(CASE WHEN dti IS NULL          THEN 1 ELSE 0 END)       AS no_dti,
    ROUND(AVG(credit_score), 0)                                 AS avg_credit_score,
    ROUND(AVG(ltv), 1)                                          AS avg_ltv,
    ROUND(AVG(dti), 1)                                          AS avg_dti,
    ROUND(AVG(interest_rate), 2)                                AS avg_rate,
    ROUND(AVG(original_upb), 0)                                 AS avg_loan_amount
FROM stg.loans;

SELECT
    (SELECT COUNT(*) FROM stg.loan_months
      WHERE zero_balance_code IS NOT NULL)                      AS ending_rows,
    (SELECT COUNT(DISTINCT loan_id) FROM stg.loan_months
      WHERE zero_balance_code IS NOT NULL)                      AS loans_that_ended,
    (SELECT COUNT(*) FROM stg.loan_months m
      JOIN (SELECT loan_id, MIN(month) AS end_month
              FROM stg.loan_months
             WHERE zero_balance_code IS NOT NULL
             GROUP BY loan_id) e ON e.loan_id = m.loan_id
     WHERE m.month > e.end_month)                               AS rows_after_the_end;

SELECT
    COUNT(*)                                                    AS rows_with_a_previous_row,
    SUM(CASE WHEN month <> prev_month + INTERVAL '1 month'
             THEN 1 ELSE 0 END)                                 AS rows_after_a_gap
FROM (
    SELECT month,
           LAG(month) OVER (PARTITION BY loan_id ORDER BY month) AS prev_month
    FROM stg.loan_months
) t
WHERE prev_month IS NOT NULL;
