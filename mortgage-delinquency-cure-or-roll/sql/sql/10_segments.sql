-- 10_segments.sql

DROP TABLE IF EXISTS mart.segment_rates;

CREATE TABLE mart.segment_rates AS
WITH e AS (
    SELECT * FROM mart.dq_event_facts WHERE in_study
),
banded AS (
    SELECT period, serious_roll, next_month_outcome,
           'Late months in past 12' AS factor,
           CASE WHEN late_months_prev12 = 0 THEN 'None'
                WHEN late_months_prev12 <= 2 THEN '1 to 2'
                WHEN late_months_prev12 <= 5 THEN '3 to 5'
                ELSE '6 or more' END AS band,
           CASE WHEN late_months_prev12 = 0 THEN 1
                WHEN late_months_prev12 <= 2 THEN 2
                WHEN late_months_prev12 <= 5 THEN 3
                ELSE 4 END AS band_order
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Credit score at start',
           CASE WHEN credit_score IS NULL THEN 'Unknown'
                WHEN credit_score < 640 THEN 'Below 640'
                WHEN credit_score < 680 THEN '640 to 679'
                WHEN credit_score < 720 THEN '680 to 719'
                WHEN credit_score < 760 THEN '720 to 759'
                ELSE '760 or more' END,
           CASE WHEN credit_score IS NULL THEN 9
                WHEN credit_score < 640 THEN 1
                WHEN credit_score < 680 THEN 2
                WHEN credit_score < 720 THEN 3
                WHEN credit_score < 760 THEN 4
                ELSE 5 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Number of borrowers',
           CASE WHEN number_of_borrowers = 1 THEN 'One' ELSE 'Two or more' END,
           CASE WHEN number_of_borrowers = 1 THEN 1 ELSE 2 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Loan modified before',
           CASE WHEN modified_before THEN 'Yes' ELSE 'No' END,
           CASE WHEN modified_before THEN 2 ELSE 1 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Payment deferral before',
           CASE WHEN deferral_before THEN 'Yes' ELSE 'No' END,
           CASE WHEN deferral_before THEN 2 ELSE 1 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'First-time home buyer',
           CASE WHEN first_time_homebuyer = 'Y' THEN 'Yes' ELSE 'No' END,
           CASE WHEN first_time_homebuyer = 'Y' THEN 2 ELSE 1 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Loan-to-value at start',
           CASE WHEN ltv IS NULL THEN 'Unknown'
                WHEN ltv <= 60 THEN '60% or less'
                WHEN ltv <= 80 THEN '61% to 80%'
                WHEN ltv <= 90 THEN '81% to 90%'
                ELSE 'Over 90%' END,
           CASE WHEN ltv IS NULL THEN 9
                WHEN ltv <= 60 THEN 1
                WHEN ltv <= 80 THEN 2
                WHEN ltv <= 90 THEN 3
                ELSE 4 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Debt-to-income at start',
           CASE WHEN dti IS NULL THEN 'Unknown'
                WHEN dti < 30 THEN 'Below 30%'
                WHEN dti < 40 THEN '30% to 39%'
                WHEN dti <= 45 THEN '40% to 45%'
                ELSE 'Over 45%' END,
           CASE WHEN dti IS NULL THEN 9
                WHEN dti < 30 THEN 1
                WHEN dti < 40 THEN 2
                WHEN dti <= 45 THEN 3
                ELSE 4 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Interest rate',
           CASE WHEN interest_rate < 3.5 THEN 'Below 3.5%'
                WHEN interest_rate < 4.0 THEN '3.5% to 3.99%'
                WHEN interest_rate < 4.5 THEN '4.0% to 4.49%'
                WHEN interest_rate < 5.0 THEN '4.5% to 4.99%'
                ELSE '5% or more' END,
           CASE WHEN interest_rate < 3.5 THEN 1
                WHEN interest_rate < 4.0 THEN 2
                WHEN interest_rate < 4.5 THEN 3
                WHEN interest_rate < 5.0 THEN 4
                ELSE 5 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Occupancy',
           CASE occupancy WHEN 'P' THEN 'Own home' WHEN 'I' THEN 'Investment'
                          WHEN 'S' THEN 'Second home' ELSE 'Unknown' END,
           CASE occupancy WHEN 'P' THEN 1 WHEN 'S' THEN 2 WHEN 'I' THEN 3 ELSE 9 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Loan purpose',
           CASE loan_purpose WHEN 'P' THEN 'Purchase' WHEN 'C' THEN 'Cash-out refinance'
                             WHEN 'N' THEN 'Refinance, no cash out' ELSE 'Unknown' END,
           CASE loan_purpose WHEN 'P' THEN 1 WHEN 'N' THEN 2 WHEN 'C' THEN 3 ELSE 9 END
    FROM e
    UNION ALL
    SELECT period, serious_roll, next_month_outcome, 'Loan age',
           CASE WHEN loan_age <= 12 THEN '0 to 12 months'
                WHEN loan_age <= 36 THEN '13 to 36 months'
                WHEN loan_age <= 60 THEN '37 to 60 months'
                ELSE 'Over 60 months' END,
           CASE WHEN loan_age <= 12 THEN 1
                WHEN loan_age <= 36 THEN 2
                WHEN loan_age <= 60 THEN 3
                ELSE 4 END
    FROM e
),
both_periods AS (
    SELECT * FROM banded
    UNION ALL
    SELECT 'All study events', serious_roll, next_month_outcome, factor, band, band_order
    FROM banded
)
SELECT
    period,
    factor,
    band,
    band_order,
    COUNT(*)                                                       AS events,
    SUM(serious_roll)                                              AS serious_rolls,
    SUM(CASE WHEN next_month_outcome = 'Cured' THEN 1 ELSE 0 END)  AS cured_next_month,
    ROUND(100.0 * SUM(serious_roll) / COUNT(*), 2)                 AS serious_roll_pct,
    ROUND(100.0 * SUM(CASE WHEN next_month_outcome = 'Cured' THEN 1 ELSE 0 END)
          / COUNT(*), 2)                                           AS cured_next_month_pct
FROM both_periods
GROUP BY period, factor, band, band_order
HAVING COUNT(*) >= 100;          
SELECT factor, band, events, serious_roll_pct, cured_next_month_pct
FROM mart.segment_rates
WHERE period = 'After COVID'
ORDER BY factor, band_order;
