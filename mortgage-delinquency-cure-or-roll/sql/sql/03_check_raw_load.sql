-- 03_check_raw_load.sql

SELECT
    2000 + SUBSTRING(loan_id, 2, 2)::INTEGER   AS loan_year,
    COUNT(*)                                   AS loans,
    COUNT(DISTINCT loan_id)                    AS different_loan_ids
FROM raw.orig
GROUP BY 1
ORDER BY 1;

SELECT 'monthly rows in total'                       AS check_name, COUNT(*) AS result
FROM raw.perf
UNION ALL
SELECT 'loans in the monthly file',                  COUNT(DISTINCT loan_id)
FROM raw.perf
UNION ALL
SELECT 'monthly rows with no matching loan',         COUNT(*)
FROM raw.perf p
WHERE NOT EXISTS (SELECT 1 FROM raw.orig o WHERE o.loan_id = p.loan_id)
UNION ALL
SELECT 'loans with no monthly rows',                 COUNT(*)
FROM raw.orig o
WHERE NOT EXISTS (SELECT 1 FROM raw.perf p WHERE p.loan_id = o.loan_id);

SELECT credit_score, first_payment_date, maturity_date, original_upb,
       original_interest_rate, ltv, dti, property_state, loan_id,
       original_loan_term, seller_name
FROM raw.orig
LIMIT 5;

SELECT loan_id, period, current_upb, delinquency_status, loan_age,
       zero_balance_code, payment_deferral_flag, borrower_assistance_plan, servicer_name
FROM raw.perf
LIMIT 5;
