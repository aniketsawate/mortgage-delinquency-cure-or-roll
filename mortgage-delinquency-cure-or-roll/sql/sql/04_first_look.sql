-- 04_first_look.sql

SELECT
    delinquency_status,
    COUNT(*)                                            AS monthly_rows,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 3)  AS pct
FROM raw.perf
GROUP BY delinquency_status
ORDER BY delinquency_status;

SELECT
    COUNT(*)                                                    AS loans,
    SUM(CASE WHEN credit_score = '9999'     THEN 1 ELSE 0 END)  AS credit_score_9999,
    SUM(CASE WHEN ltv = '999'               THEN 1 ELSE 0 END)  AS ltv_999,
    SUM(CASE WHEN cltv = '999'              THEN 1 ELSE 0 END)  AS cltv_999,
    SUM(CASE WHEN dti = '999'               THEN 1 ELSE 0 END)  AS dti_999,
    SUM(CASE WHEN mi_pct = '999'            THEN 1 ELSE 0 END)  AS mi_pct_999,
    SUM(CASE WHEN first_time_homebuyer_flag = '9' THEN 1 ELSE 0 END) AS homebuyer_9,
    SUM(CASE WHEN number_of_borrowers = '99' THEN 1 ELSE 0 END) AS borrowers_99,
    SUM(CASE WHEN credit_score IS NULL      THEN 1 ELSE 0 END)  AS credit_score_blank,
    SUM(CASE WHEN msa IS NULL               THEN 1 ELSE 0 END)  AS msa_blank
FROM raw.orig;

SELECT
    MIN(period)                                AS first_month,
    MAX(period)                                AS last_month,
    ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT loan_id), 1)
                                               AS avg_months_per_loan,
    SUM(CASE WHEN borrower_assistance_plan = 'F' THEN 1 ELSE 0 END)
                                               AS rows_in_payment_pause
FROM raw.perf;

SELECT 'zero_balance_code' AS column_name, zero_balance_code AS code, COUNT(*) AS monthly_rows
FROM raw.perf GROUP BY zero_balance_code
UNION ALL
SELECT 'modification_flag', modification_flag, COUNT(*)
FROM raw.perf GROUP BY modification_flag
UNION ALL
SELECT 'payment_deferral_flag', payment_deferral_flag, COUNT(*)
FROM raw.perf GROUP BY payment_deferral_flag
UNION ALL
SELECT 'borrower_assistance_plan', borrower_assistance_plan, COUNT(*)
FROM raw.perf GROUP BY borrower_assistance_plan
UNION ALL
SELECT 'disaster_delinquency_flag', disaster_delinquency_flag, COUNT(*)
FROM raw.perf GROUP BY disaster_delinquency_flag
ORDER BY column_name, code;
