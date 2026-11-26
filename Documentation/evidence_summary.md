# SwiftTrans query evidence summary

Use these captions with the readable result grids from MySQL Workbench. Save the result grids or export tables for the final ZIP; this summary helps label them and is not a substitute for the actual SQL outputs.

## 1. Source-to-fact reconciliation

**Caption:** Bronze source records reconcile to the accepted Silver deliveries and the final fact grain.

| Measure | Result |
|---|---:|
| Bronze delivery rows | 2,420 |
| Distinct delivery IDs | 2,400 |
| Older duplicate versions audited | 20 |
| Fact rows | 2,400 |
| Distinct fact delivery IDs | 2,400 |
| Eligible deliveries | 2,161 |

## 2. Dimension counts

**Caption:** The Gold warehouse contains the required date, route, driver, vehicle and customer dimensions.

| Dimension | Rows |
|---|---:|
| Date | 365 |
| Route | 8 |
| Driver | 16 |
| Vehicle | 12 |
| Customer | 80 |

## 3. On-time performance

**Caption:** The lowest and highest route results include eligible counts so the percentages can be interpreted with their sample sizes.

| Comparison | Eligible deliveries | On-time deliveries | On-time rate |
|---|---:|---:|---:|
| R001 Dublin–Cork (lowest route rate) | 468 | 276 | 58.97% |
| R008 Limerick–Galway (highest route rate) | 100 | 84 | 84.00% |

**Caption:** Monthly punctuality uses scheduled arrival month consistently.

| Month | On-time rate |
|---|---:|
| January 2025 (lowest month rate) | 60.34% |
| August 2025 (highest month rate) | 83.06% |

**Caption:** Driver and vehicle comparisons show the eligible counts and should be treated as signals for review, not proof of cause.

| Resource | Eligible deliveries | On-time rate |
|---|---:|---:|
| Driver 02 | 170 | 60.00% |
| Vehicle V003 | 219 | 60.27% |

## 4. Quality checks

**Caption:** Missing arrival times, unmatched reference IDs and timestamp-order exceptions remain visible and are not silently corrected.

| Check | Count |
|---|---:|
| Completed deliveries missing scheduled arrival | 10 |
| Completed deliveries missing actual arrival | 15 |
| Completed deliveries missing either arrival time | 25 |
| Unmatched route IDs | 10 |
| Unmatched driver IDs | 6 |
| Unmatched vehicle IDs | 6 |
| Unmatched customer IDs | 8 |
| Pickup earlier than booking | 8 |
| Arrival earlier than pickup | 7 |
| Cancelled deliveries | 120 |
| Incomplete deliveries | 94 |

## 5. Additional time measures

**Caption:** The late-minute averages distinguish all eligible deliveries from late deliveries only. Booking-to-pickup is measured only when both timestamps are present.

| Measure | Result |
|---|---:|
| Mean late minutes per eligible delivery | 14.99 minutes |
| Mean late minutes per late delivery only | 50.01 minutes |
| Deliveries with booking and pickup timestamps | 2,280 |
| Mean booking-to-pickup time | 1,622.74 minutes |
| Negative booking-to-pickup intervals flagged for review | 8 |

The figures were checked against the supplied source files using the latest delivery version, the cleaned IDs and statuses, and the KPI rules in the SQL. The booking-to-pickup average is 1,622.74 minutes when each interval is counted in whole minutes. Run the queries in MySQL Workbench and compare the result grids before submission; the Markdown tables are readable summaries, not screenshots of Workbench output.
