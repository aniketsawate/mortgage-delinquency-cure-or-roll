-- 05_clean_tables.sql

SET work_mem = '256MB';   
DROP TABLE IF EXISTS stg.loans;

CREATE TABLE stg.loans AS
SELECT
    loan_id,
    2000 + SUBSTRING(loan_id, 2, 2)::INTEGER          AS loan_year,
    NULLIF(credit_score, '9999')::INTEGER             AS credit_score,
    TO_DATE(first_payment_date, 'YYYYMM')             AS first_payment_date,
    original_upb::NUMERIC                             AS original_upb,
    original_interest_rate::NUMERIC                   AS interest_rate,
    original_loan_term::INTEGER                       AS loan_term_months,
    NULLIF(ltv, '999')::INTEGER                       AS ltv,
    NULLIF(cltv, '999')::INTEGER                      AS cltv,
    NULLIF(dti, '999')::INTEGER                       AS dti,
    NULLIF(mi_pct, '999')::INTEGER                    AS mi_pct,
    NULLIF(first_time_homebuyer_flag, '9')            AS first_time_homebuyer,
    NULLIF(occupancy_status, '9')                     AS occupancy,
    NULLIF(loan_purpose, '9')                         AS loan_purpose,
    NULLIF(channel, '9')                              AS channel,
    NULLIF(property_type, '99')                       AS property_type,
    NULLIF(number_of_units, '99')::INTEGER            AS number_of_units,
    NULLIF(number_of_borrowers, '99')::INTEGER        AS number_of_borrowers,
    property_state,
    seller_name
FROM raw.orig;

ALTER TABLE stg.loans ADD PRIMARY KEY (loan_id);

DROP TABLE IF EXISTS stg.loan_months;

CREATE TABLE stg.loan_months AS
SELECT
    loan_id,
    TO_DATE(period, 'YYYYMM')                         AS month,
    loan_age::INTEGER                                 AS loan_age,
    current_upb::NUMERIC                              AS balance,
    delinquency_status                                AS status_code,
    CASE
        WHEN delinquency_status ~ '^[0-9]+$'
        THEN delinquency_status::INTEGER
        ELSE NULL
    END                                               AS months_behind,
    (delinquency_status = 'RA')                       AS is_foreclosed_home,
    (borrower_assistance_plan = 'F')                  AS in_payment_pause,
    borrower_assistance_plan,
    payment_deferral_flag,
    modification_flag,
    disaster_delinquency_flag                         AS disaster_flag,
    zero_balance_code,
    TO_DATE(zero_balance_date, 'YYYYMM')              AS zero_balance_date,
    current_interest_rate::NUMERIC                    AS current_interest_rate,
    NULLIF(eltv, '999')::INTEGER                      AS current_ltv
FROM raw.perf;

CREATE INDEX idx_loan_months ON stg.loan_months (loan_id, month);
ANALYZE stg.loans;
ANALYZE stg.loan_months;
