-- 09_dq_events.sql

SET work_mem = '256MB';

DROP TABLE IF EXISTS mart.dq_events;

CREATE TABLE mart.dq_events AS
SELECT
    s.loan_id,
    s.month                                               AS event_month,
    CASE
        WHEN s.month <= DATE '2019-08-01' THEN 'Before COVID'
        WHEN s.month <= DATE '2021-12-01' THEN 'COVID years'
        WHEN s.month <= DATE '2025-09-01' THEN 'After COVID'
        ELSE                                   'Too recent'
    END                                                   AS period,
    (s.pause_month
     OR COALESCE(s.prev_pause_month, FALSE)
     OR COALESCE(s.next_pause_month, FALSE))              AS pause_related,
    s.loan_age,
    s.balance,
    s.current_ltv,
    s.late_months_prev12,
    (s.late_months_before > 0)                            AS was_late_before,
    COALESCE(s.modification_flag IN ('Y', 'P'), FALSE)    AS modified_before,
    COALESCE(s.payment_deferral_flag IN ('C', 'P'), FALSE) AS deferral_before,
    l.loan_year,
    l.credit_score,
    l.ltv,
    l.cltv,
    l.dti,
    l.interest_rate,
    l.original_upb,
    l.loan_term_months,
    l.loan_purpose,
    l.occupancy,
    l.channel,
    l.property_type,
    l.first_time_homebuyer,
    l.number_of_borrowers,
    l.property_state,
    l.mi_pct
FROM mart.loan_month_states s
JOIN stg.loans l ON l.loan_id = s.loan_id
WHERE s.state      = '30 days'
  AND s.prev_state = 'Current'
  AND s.month      = s.prev_month + INTERVAL '1 month';

ALTER TABLE mart.dq_events ADD PRIMARY KEY (loan_id, event_month);

DROP TABLE IF EXISTS mart.dq_event_outcomes;

CREATE TABLE mart.dq_event_outcomes AS
SELECT
    e.loan_id,
    e.event_month,
    COUNT(f.month)                                            AS months_followed,
    MAX(f.state) FILTER (WHERE f.month = e.event_month + INTERVAL '1 month')
                                                              AS next_state,
    MIN(f.month) FILTER (WHERE f.state = 'Current')           AS first_cure_month,
    MIN(f.month) FILTER (WHERE f.state IN
        ('90 days', '120+ days', 'Home taken', 'Ended in default'))
                                                              AS first_90_month,
    MIN(f.month) FILTER (WHERE f.state = 'Paid off')          AS paid_off_month,
    MIN(f.month) FILTER (WHERE f.state = 'Removed')           AS removed_month,
    MAX(f.months_behind)                                      AS worst_months_behind,
    MIN(f.month) FILTER (WHERE f.payment_deferral_flag = 'C'
                            OR f.modification_flag = 'Y'
                            OR f.borrower_assistance_plan IN ('R', 'T'))
                                                              AS first_help_month,
    COALESCE(BOOL_OR(f.pause_month), FALSE)                   AS pause_in_window
FROM mart.dq_events e
LEFT JOIN mart.loan_month_states f
       ON f.loan_id = e.loan_id
      AND f.month   > e.event_month
      AND f.month  <= e.event_month + INTERVAL '6 months'
GROUP BY e.loan_id, e.event_month;

ALTER TABLE mart.dq_event_outcomes ADD PRIMARY KEY (loan_id, event_month);

DROP TABLE IF EXISTS mart.dq_event_facts;

CREATE TABLE mart.dq_event_facts AS
SELECT
    e.*,
    o.months_followed,
    o.next_state,
    CASE o.next_state
        WHEN 'Current'  THEN 'Cured'
        WHEN '30 days'  THEN 'Still 30 days late'
        WHEN '60 days'  THEN 'Rolled to 60 days'
        WHEN 'Paid off' THEN 'Paid off'
        ELSE                 'Other'
    END                                                       AS next_month_outcome,
    CASE
        WHEN o.first_90_month   IS NOT NULL THEN 'Rolled to 90+ days'
        WHEN o.first_cure_month IS NOT NULL THEN 'Cured'
        WHEN o.paid_off_month   IS NOT NULL THEN 'Paid off'
        WHEN o.removed_month    IS NOT NULL THEN 'Other'
        ELSE                                     'Still late (under 90 days)'
    END                                                       AS outcome_6m,
    (o.first_90_month IS NOT NULL)::INTEGER                   AS serious_roll,
    CASE
        WHEN o.first_90_month IS NOT NULL OR o.first_cure_month IS NULL THEN NULL
        WHEN o.first_help_month IS NOT NULL
         AND o.first_help_month <= o.first_cure_month              THEN 'Cured with lender help'
        ELSE                                                            'Cured on own'
    END                                                       AS cure_type,
    (EXTRACT(YEAR  FROM AGE(o.first_cure_month, e.event_month)) * 12
     + EXTRACT(MONTH FROM AGE(o.first_cure_month, e.event_month)))::INTEGER
                                                              AS months_to_cure,
    o.pause_in_window,
    (e.period IN ('Before COVID', 'After COVID')
     AND NOT e.pause_related
     AND NOT o.pause_in_window)                               AS in_study
FROM mart.dq_events e
JOIN mart.dq_event_outcomes o
  ON o.loan_id = e.loan_id AND o.event_month = e.event_month;

ALTER TABLE mart.dq_event_facts ADD PRIMARY KEY (loan_id, event_month);
ANALYZE mart.dq_event_facts;

SELECT
    period,
    COUNT(*)                                              AS events,
    SUM(CASE WHEN pause_related   THEN 1 ELSE 0 END)      AS pause_at_event,
    SUM(CASE WHEN pause_in_window AND NOT pause_related THEN 1 ELSE 0 END)
                                                          AS pause_later_in_window,
    SUM(CASE WHEN in_study THEN 1 ELSE 0 END)             AS events_in_study
FROM mart.dq_event_facts
GROUP BY period
ORDER BY MIN(event_month);

SELECT period, outcome_6m,
       COUNT(*)                                                         AS events,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY period), 1) AS pct
FROM mart.dq_event_facts
WHERE in_study
GROUP BY period, outcome_6m
ORDER BY period DESC, events DESC;

SELECT period, next_month_outcome,
       COUNT(*)                                                         AS events,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY period), 1) AS pct
FROM mart.dq_event_facts
WHERE in_study
GROUP BY period, next_month_outcome
ORDER BY period DESC, events DESC;

SELECT period, cure_type,
       COUNT(*)                                                         AS cured_events,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY period), 1) AS pct
FROM mart.dq_event_facts
WHERE in_study AND cure_type IS NOT NULL
GROUP BY period, cure_type
ORDER BY period DESC, cured_events DESC;

SELECT period, months_to_cure, COUNT(*) AS cured_events
FROM mart.dq_event_facts
WHERE in_study AND outcome_6m = 'Cured'
GROUP BY period, months_to_cure
ORDER BY period DESC, months_to_cure;

SELECT period, pause_related,
       COUNT(*)                                AS events,
       ROUND(100.0 * AVG(serious_roll), 1)     AS serious_roll_pct
FROM mart.dq_event_facts
WHERE period <> 'Too recent'
GROUP BY period, pause_related
ORDER BY MIN(event_month), pause_related;
