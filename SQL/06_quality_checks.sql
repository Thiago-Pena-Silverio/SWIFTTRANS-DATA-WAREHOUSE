-- Data quality checks. Run after loading the Gold warehouse.
USE swifttrans_ca1;

-- 1. Reconcile Bronze rows, unique deliveries, older versions and fact rows.
SELECT
    (SELECT COUNT(*) FROM bronze_deliveries) AS bronze_source_rows,
    (SELECT COUNT(DISTINCT TRIM(delivery_id)) FROM bronze_deliveries) AS unique_delivery_ids,
    (SELECT COUNT(*) FROM silver_duplicate_audit) AS duplicate_versions,
    (SELECT COUNT(*) FROM silver_deliveries) AS silver_delivery_rows,
    (SELECT COUNT(*) FROM fact_delivery) AS fact_rows,
    (SELECT COUNT(DISTINCT delivery_id) FROM fact_delivery) AS unique_fact_delivery_ids;

-- 2. Show each older version and the source row chosen for that delivery.
SELECT
    delivery_id,
    source_record_id AS duplicate_source_record,
    selected_source_record_id AS accepted_source_record,
    duplicate_rank
FROM silver_duplicate_audit
ORDER BY delivery_id, duplicate_rank;

-- 3. Count missing arrival values that exclude completed rows from the KPI.
SELECT
    SUM(CASE WHEN scheduled_arrival_timestamp IS NULL THEN 1 ELSE 0 END)
        AS missing_scheduled_arrival,
    SUM(CASE WHEN actual_arrival_timestamp IS NULL THEN 1 ELSE 0 END)
        AS missing_actual_arrival,
    SUM(CASE
        WHEN scheduled_arrival_timestamp IS NULL OR actual_arrival_timestamp IS NULL
        THEN 1 ELSE 0
    END) AS missing_either_arrival
FROM fact_delivery
WHERE delivery_status = 'COMPLETED';

-- 4. Count missing lookups to each of the four reference dimensions.
SELECT
    SUM(CASE WHEN route_key IS NULL THEN 1 ELSE 0 END) AS unmatched_route,
    SUM(CASE WHEN driver_key IS NULL THEN 1 ELSE 0 END) AS unmatched_driver,
    SUM(CASE WHEN vehicle_key IS NULL THEN 1 ELSE 0 END) AS unmatched_vehicle,
    SUM(CASE WHEN customer_key IS NULL THEN 1 ELSE 0 END) AS unmatched_customer
FROM fact_delivery;

-- 5. Find event times that appear out of order. Review them; do not change them automatically.
SELECT
    SUM(CASE WHEN actual_pickup_timestamp < booking_timestamp THEN 1 ELSE 0 END)
        AS pickup_before_booking,
    SUM(CASE WHEN actual_arrival_timestamp < actual_pickup_timestamp THEN 1 ELSE 0 END)
        AS arrival_before_pickup
FROM fact_delivery;

-- 6. Count deliveries by status and show which ones enter the KPI.
SELECT
    delivery_status,
    is_eligible,
    COUNT(*) AS delivery_count
FROM fact_delivery
GROUP BY delivery_status, is_eligible
ORDER BY delivery_status, is_eligible;
