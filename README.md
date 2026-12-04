# delivery-performance-analysis
Supply chain shipping performance analysis using Python, PostgreSQL, and Google Sheets, with order-level KPIs and a dashboard.
# Delivery Performance Analysis

## Project Overview
This project analyzes shipping performance using Python, PostgreSQL,
and Google Sheets. The goal is to identify missed shipping schedules,
compare shipping methods, and investigate regional differences.

## Tools Used
- Python: prepare the source CSV for database import.
- PostgreSQL: validate records and calculate order-level metrics.
- Google Sheets: create charts and a summary dashboard.

## Dataset and Preparation
The source contained 180,519 order-item records representing
65,752 unique orders.

Checks found no missing order IDs, missing shipping durations,
negative shipping durations, or conflicting shipping details
within orders.

The analysis counted each eligible order once. Eligibility rules
retained recognized shipping outcomes and excluded canceled
shipments and suspected-fraud orders.

The final analysis included 62,897 orders.

## Key Results

| Metric | Result |
|---|---:|
| Eligible orders | 62,897 |
| On-time or early orders | 26,849 |
| Late orders | 36,048 |
| On-time rate | 42.69% |
| Late rate | 57.31% |
| Average delay among late orders | 1.62 days |

## Shipping-Method Findings

| Shipping Method | On-Time Rate | Average Actual Days | Scheduled Days |
|---|---:|---:|---:|
| Standard Class | 60.15% | 3.99 | 4 |
| Same Day | 51.63% | 0.48 | 0 |
| Second Class | 20.01% | 4.00 | 2 |
| First Class | 0.00% | 2.00 | 1 |

First Class shipped faster than Standard Class but consistently
missed its shorter schedule. Second Class and Standard Class had
similar actual shipping times despite different promised schedules.

## Regional Findings
Western Europe and Central America accounted for approximately
29.79% of all late orders. Both also handled high order volumes,
so late-order counts alone do not indicate worse reliability.

A shipping-method-mix benchmark compared each region's actual
on-time rate with the rate expected from its mix of shipping methods.
Western Europe was 0.71 percentage points below this benchmark,
while Central America was 0.04 points above it.

## Recommendations
- Validate the unusually regular shipping-time patterns.
- Investigate First Class's consistent mismatch between actual
  and scheduled shipping days.
- Review why Second Class does not show faster average shipping
  than Standard Class in this dataset.
- Evaluate regional order volume and shipping-method mix together.

## Metric Definitions
- On time: actual shipping days are less than or equal to scheduled days.
- Days late: actual shipping days minus scheduled days.
- Average days late: calculated only for late orders.
- Regional benchmark: the weighted average of overall shipping-method
  on-time rates, using each region's order mix.

## Limitations
This analysis uses recorded shipping durations, not independently
verified customer receipt timestamps. Findings describe associations,
not proven causes. The regional benchmark uses the same dataset and
is not an independent target. No operational changes or financial
savings have been demonstrated.

## Data Source
Constante, F., Silva, F., and Pereira, A. (2019).
DataCo SMART SUPPLY CHAIN FOR BIG DATA ANALYSIS.
Mendeley Data, Version 5. License: CC BY 4.0.

https://doi.org/10.17632/8gx2fvg2k6.5

## Author
Asim Aslam
