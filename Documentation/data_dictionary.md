# SwiftTrans star schema and data dictionary

## Fact grain

One row in `fact_delivery` represents one unique delivery ID. The table retains all 2,400 accepted deliveries, including records excluded from punctuality calculations. A delivery is eligible only when its status is `COMPLETED` and both scheduled and actual arrival timestamps are present. The reporting date is the scheduled arrival date.

The star schema is shown in [star schema](../Diagrams/Star_Schema.svg).

## Fact table

| Column | Type | Meaning and rule |
|---|---|---|
| `delivery_key` | INT | Surrogate primary key for the fact row. |
| `delivery_id` | VARCHAR(16) | Source delivery ID; unique and retained for traceability. |
| `source_record_id` | VARCHAR(16) | Source row selected for this delivery. |
| `date_key` | INT | Foreign key to `dim_date`, based on scheduled arrival date; NULL when that date is missing. |
| `route_key` | INT | Foreign key to `dim_route`; NULL when no matching route is found. |
| `driver_key` | INT | Foreign key to `dim_driver`; NULL when no matching driver is found. |
| `vehicle_key` | INT | Foreign key to `dim_vehicle`; NULL when no matching vehicle is found. |
| `customer_key` | INT | Foreign key to `dim_customer`; NULL when no matching customer is found. |
| `delivery_status` | VARCHAR(20) | Cleaned status, such as `COMPLETED`, `CANCELLED` or `INCOMPLETE`. |
| `booking_timestamp` | DATETIME | Booking time from the accepted source record. |
| `actual_pickup_timestamp` | DATETIME | Actual pickup time from the accepted source record. |
| `scheduled_arrival_timestamp` | DATETIME | Planned arrival time; used for the reporting date and punctuality check. |
| `actual_arrival_timestamp` | DATETIME | Actual arrival time. |
| `is_eligible` | TINYINT | 1 when completed with both arrival timestamps; otherwise 0. |
| `is_on_time` | TINYINT | 1 when eligible and actual arrival is at or before scheduled arrival; 0 when eligible but late; NULL when not eligible. |
| `arrival_variance_minutes` | INT | Actual minus scheduled arrival in minutes; negative means early. NULL when not eligible. |
| `late_minutes` | INT | Maximum of 0 and arrival variance, in minutes; NULL when not eligible. |
| `batch_id` | VARCHAR(20) | Source batch value retained for traceability. |
| `source_file` | VARCHAR(50) | Source filename retained for traceability. |

## Dimensions

| Table | Key | Other columns | Description |
|---|---|---|---|
| `dim_date` | `date_key` surrogate PK | `date_value` DATE, `calendar_year` INT, `calendar_month` INT, `month_name` VARCHAR(12), `day_of_month` INT, `day_of_week` VARCHAR(12) | Calendar detail for the scheduled arrival date. |
| `dim_route` | `route_key` surrogate PK | `route_id` VARCHAR(10), `route_name` VARCHAR(80), `origin_city` VARCHAR(40), `destination_city` VARCHAR(40), `planned_distance_km` DECIMAL(8,2), `planned_transit_minutes` INT | Route details. Distance is in kilometres and planned transit is in minutes. |
| `dim_driver` | `driver_key` surrogate PK | `driver_id` VARCHAR(10), `driver_name` VARCHAR(60), `home_depot` VARCHAR(40), `experience_years` INT | Driver details. The source driver ID is retained as a natural key. |
| `dim_vehicle` | `vehicle_key` surrogate PK | `vehicle_id` VARCHAR(10), `vehicle_label` VARCHAR(60), `vehicle_type` VARCHAR(30), `home_depot` VARCHAR(40) | Vehicle details. The source vehicle ID is retained as a natural key. |
| `dim_customer` | `customer_key` surrogate PK | `customer_id` VARCHAR(10), `customer_name` VARCHAR(80), `customer_segment` VARCHAR(40), `city` VARCHAR(40) | Customer details. The source customer ID is retained as a natural key. |

## Transformation and interpretation notes

- Delivery, route, driver, vehicle and customer IDs are trimmed and stored in uppercase in Silver before key lookups. Bronze keeps the original values.
- All timestamps in the supplied files are UTC. The project stores them as supplied and does not apply a timezone conversion.
- Duplicate source rows are stored in `silver_duplicate_audit`. The accepted delivery version is the row with the latest source update; ties use the lowest source record ID. The source rows reconcile as 2,420 Bronze rows = 2,400 accepted deliveries + 20 duplicate versions.
- Cancelled, incomplete and completed deliveries with missing scheduled or actual arrival timestamps remain in the fact table, but are excluded from the punctuality denominator.
- Missing timestamps stay NULL. Signed arrival variance is actual minus scheduled arrival; early arrivals are negative and are not automatically treated as errors.
- `mean_late_minutes_per_eligible_delivery` is the average of `late_minutes` across all eligible deliveries, including zero minutes for on-time and early deliveries. `mean_late_minutes_per_late_delivery` is a separate average for late deliveries only.
- `mean_booking_to_pickup_minutes` is actual pickup minus booking, in minutes, for rows with both timestamps present. Negative values are retained for review and counted by the timestamp quality check.
- A NULL dimension key indicates that the source identifier did not match a dimension record. The fact row remains available for audit, while those unmatched records should be investigated.

## Governance notes

- SwiftTrans operations should own the delivery source data; the data/analytics team should own warehouse definitions and quality reporting.
- SwiftTrans should define an approved retention period for source extracts, warehouse records and audit history, then apply its normal retention and deletion process. No retention period was supplied for this assignment.
- Customer and driver details should be accessible only to staff who need them for their work. The supplied dataset is synthetic teaching data.
