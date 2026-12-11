# Mortgage Delinquency & Cure-or-Roll Analysis

**Tools:** PostgreSQL · SQL · Power BI · DAX  
**Data source:** Freddie Mac Single-Family Loan-Level Dataset

## Project overview

This project analyses mortgage delinquency patterns using Freddie Mac's public sample loan-level data. It examines the health of a mortgage portfolio, tracks how loans move between delinquency states from month to month, and studies what happens after a loan becomes newly delinquent.

The completed implementation uses PostgreSQL for data preparation and analysis, and Power BI for a two-page dashboard. It does **not** include the machine-learning model, SQL triage/ranking, method comparison, or borrower-prioritisation components from the wider project concept.

## Business questions

1. How does the share of active loans that are 30+ or 90+ days delinquent change over time?
2. From each delinquency state, what proportion of loans return to Current, remain in the same state, or move to a more serious state in the next month?
3. After a loan moves from Current to 30 days delinquent, what happens over the following six months?
4. Which observed borrower and loan characteristics are associated with a higher serious-delinquency rate?

## Dataset

The analysis uses Freddie Mac sample origination and monthly performance files for loans originated from 2015 to 2019.

| Dataset | Records | Level of detail |
|---|---:|---|
| Origination | 250,000 | One row per loan |
| Monthly performance | 13,641,213 | One row per loan per month |

The monthly performance records span **January 2015 to March 2026**. The Power BI monthly-status output contains 123 monthly observations, from January 2016 to March 2026.

The source loan-level files are not included in this repository. Download the sample files from [Freddie Mac's Single-Family Loan-Level Dataset](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset) and follow the source's current access and usage terms.

## Data workflow

The PostgreSQL workflow separates the data into three schemas:

```text
Freddie Mac sample files
        |
        v
raw  - source fields loaded as text
        |
        v
stg  - cleaned dates, numeric fields and NULL handling
        |
        v
mart - monthly states, transitions, event outcomes and segments
        |
        v
Power BI - five aggregated summary tables and dashboard measures
```

### SQL scripts

Run the completed SQL scripts in numerical order:

| Script | Work performed |
|---|---|
| `01_create_raw_tables.sql` | Creates the `raw`, `stg` and `mart` schemas and the raw origination and performance tables. |
| `02_load_raw_files.sql` | Loads the five origination and five performance sample files. |
| `03_check_raw_load.sql` | Checks the raw data load. |
| `04_first_look.sql` | Explores the source fields, statuses and distributions. |
| `05_clean_tables.sql` | Creates typed staging tables and converts special unknown codes to NULL where appropriate. |
| `06_check_clean_tables.sql` | Validates the cleaned tables. |
| `07_monthly_states.sql` | Assigns a monthly state to each loan and derives prior-month and payment-history fields. |
| `08_roll_rates.sql` | Builds monthly portfolio-status summaries and one-month delinquency transitions. |
| `09_dq_events.sql` | Identifies newly late events and derives their next-month and six-month outcomes. |
| `10_segments.sql` | Calculates serious-roll and next-month cure rates across borrower and loan-characteristic bands. |

The main analytical tables created in the `mart` schema include:

- `loan_month_states` — one record per loan per month, with a delinquency state and historical flags.
- `monthly_status` — monthly counts of active, current and delinquent loans.
- `roll_matrix` — counts of valid one-month transitions from one loan state to another.
- `dq_events` — events where a loan moves from Current to 30 days delinquent.
- `dq_event_outcomes` and `dq_event_facts` — follow-up information and outcome labels for each event.
- `segment_rates` — event counts and serious-roll rates by characteristic and band.

### Key SQL techniques

- `COPY` for loading the source files.
- `CASE`, `NULLIF` and type casting for data cleaning and state classification.
- `LAG()` and `LEAD()` for previous- and next-month loan information.
- `PARTITION BY` and `ORDER BY` for loan-level window calculations.
- Aggregate `FILTER` clauses for conditional counts.
- Date arithmetic and conditional aggregation for monthly transitions and six-month outcomes.
- Primary keys, indexes and validation queries for data integrity and query performance.

## Analysis definitions

### Monthly delinquency monitoring

Active-loan counts and delinquency rates are calculated for each monthly snapshot. The 30+ rate includes loans 30, 60 and 90+ days delinquent. The 90+ rate focuses on the severe delinquency categories used in the project.

### Roll-rate analysis

A roll rate measures where loans in a given state last month are observed in the current month. The starting states are Current, 30 days, 60 days, 90 days and 120+ days. Only consecutive monthly observations are treated as one-month transitions. Payment-pause-related transitions are excluded from the main roll-rate percentages.

The roll-rate analysis is broader than the event analysis: it tracks transitions from multiple starting states, not only loans that newly become 30 days delinquent.

### Newly late events and six-month outcomes

A newly late event is defined as a loan that was Current in the previous month and is 30 days delinquent in the current month, with the previous observation exactly one month earlier. A loan can generate more than one event over its history if it recovers and later becomes delinquent again.

Each event is followed over the next six months. A **serious roll** is recorded if the loan reaches 90 days delinquent, 120+ days delinquent, Home taken, or Ended in default during that window. A cure is counted when the loan returns to Current without first reaching a serious-roll outcome.

For the before-versus-after comparison, the study includes eligible Before COVID and After COVID events and excludes events associated with payment pauses around the event or during the follow-up window. COVID-period events and events too recent to have the defined follow-up window are not included in that comparison.

### Event-study periods

| Period | Event months | Treatment in the event study |
|---|---|---|
| Before COVID | Through August 2019 | Included when eligible |
| COVID years | September 2019 – December 2021 | Excluded from the before/after study comparison |
| After COVID | January 2022 – September 2025 | Included when eligible |
| Too recent | After September 2025 | Excluded because the six-month follow-up window is not available in the dataset |

The portfolio roll-rate analysis uses its own monthly reporting periods: Before COVID (through February 2020), COVID years (March 2020–December 2021), and After COVID (January 2022–March 2026). These period definitions differ because the roll-rate analysis is a monthly transition analysis, while the event study needs a six-month follow-up window.

## Key findings

The figures below are based on the completed SQL outputs included with this project.

- **250,000 loans** and **13,641,213 monthly performance records** were processed.
- **70,359 newly late events** were identified. Of these, **34,428 eligible events** were included in the before/after six-month study: 17,584 Before COVID and 16,844 After COVID.
- The six-month cure share was **85.7% Before COVID** and **80.8% After COVID**.
- The six-month serious-roll rate was **7.9% Before COVID** and **10.8% After COVID**.
- In the monthly roll-rate analysis, the share of 30-day-delinquent transitions returning to Current was **52.4% Before COVID** and **42.1% After COVID**.
- In the After COVID event study, the serious-roll rate ranged from **6.6%** for events with no late months in the preceding 12 months to **23.7%** for events with six or more late months in that period.

These are descriptive associations and period comparisons. They do not establish that a borrower characteristic causes delinquency or that a particular collections action would prevent it.

## Power BI dashboard

The completed report contains two pages and uses five aggregated summary tables with 17 retained DAX measures.

### Page 1 — Portfolio Health

- KPI cards for loans in the sample, active loans, 30+ delinquency and 90+ delinquency.
- Monthly 30+ and 90+ delinquency trend.
- Roll-rate matrix showing month-to-month transitions between delinquency states, with period filtering.

![Page 1 – Portfolio Health](powerbi/screenshots/page1_portfolio_health.png)

### Page 2 — Cure or Roll

- KPI cards for study events, next-month cure, six-month cure and serious-roll rate.
- Monthly count of newly late events, with pause-related events distinguished.
- Six-month outcome comparison for eligible Before COVID and After COVID events.
- Segment analysis of serious-roll rates by borrower and loan characteristics.

![Page 2 – Cure or Roll](powerbi/screenshots/page2_cure_or_roll.png)

### Power BI summary tables

| CSV file | Purpose |
|---|---|
| `pbi_facts.csv` | Project-level headline figures |
| `pbi_monthly_status.csv` | Monthly portfolio status and delinquency trends |
| `pbi_roll_matrix.csv` | Counts of transitions by period, starting state and destination state |
| `pbi_event_outcomes.csv` | Newly late event counts and outcome categories |
| `pbi_segment_rates.csv` | Serious-roll and cure rates by segment |

The DAX measures are documented in `powerbi/dax_measures.txt`.

## Repository structure

```text
.
├── README.md
├── sql/
│   ├── 01_create_raw_tables.sql
│   ├── 02_load_raw_files.sql
│   ├── 03_check_raw_load.sql
│   ├── 04_first_look.sql
│   ├── 05_clean_tables.sql
│   ├── 06_check_clean_tables.sql
│   ├── 07_monthly_states.sql
│   ├── 08_roll_rates.sql
│   ├── 09_dq_events.sql
│   └── 10_segments.sql
├── powerbi/
│   ├── Mortgage_Delinquency_Dashboard.pbix
│   ├── dax_measures.txt
│   └── screenshots/
│       ├── page1_portfolio_health.png
│       └── page2_cure_or_roll.png
├── outputs/
│   ├── pbi_facts.csv
│   ├── pbi_monthly_status.csv
│   ├── pbi_roll_matrix.csv
│   ├── pbi_event_outcomes.csv
│   └── pbi_segment_rates.csv
└── docs/
    ├── data_dictionary.md
    ├── metric_definitions.md
    └── limitations.md
```

## How to reproduce

1. Download the Freddie Mac sample origination and performance files for 2015–2019 from the [Freddie Mac dataset page](https://www.freddiemac.com/research/datasets/sf-loanlevel-dataset).
2. Create a PostgreSQL database, for example `freddie_mac`.
3. Run `sql/01_create_raw_tables.sql`.
4. Update the file paths in `sql/02_load_raw_files.sql` to the location accessible to the PostgreSQL server, then run it.
5. Run `sql/03_check_raw_load.sql` through `sql/10_segments.sql` in order.
6. In Power BI Desktop, use **Get Data → Text/CSV** to import the five CSV files from `outputs/` (or connect to the corresponding aggregated tables in PostgreSQL if you have exported them there).
7. Recreate or open the report using the measures in `powerbi/dax_measures.txt`.

The included CSVs are aggregated reporting outputs; they are not a substitute for the original loan-level source files when rebuilding the SQL pipeline.

## Limitations

- The analysis uses a sample of loans originated from 2015 to 2019, not the entire Freddie Mac mortgage portfolio.
- Credit score, DTI and original LTV are captured at origination and may not reflect the borrower's current financial position.
- The dataset does not contain collections-call or borrower-contact records, so the analysis cannot measure the effect of contacting a borrower.
- Payment-pause-related events are excluded from the main six-month study; the findings should not be applied directly to disaster or payment-pause workflows.
- Segment comparisons are observational, not causal, and should not be treated as individual borrower predictions.
- No machine-learning model, individual risk score, SQL triage/ranking system or collection-priority recommendation is included in this completed project.

## Data-use note

The downloaded loan-level source files are intentionally not included in this repository. Only SQL code, documentation, dashboard assets and aggregated summary outputs are shared. Obtain the source data directly from Freddie Mac and comply with its current terms of use.
