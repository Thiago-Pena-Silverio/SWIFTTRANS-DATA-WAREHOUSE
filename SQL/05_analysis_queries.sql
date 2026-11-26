USE swifttrans_ca1;

-- 1. On-time performance by route
SELECT
    r.route_id,
    r.route_name,
    SUM(f.is_eligible) AS eligible_deliveries,
    SUM(f.is_on_time) AS on_time_deliveries,
    CASE
        WHEN SUM(f.is_eligible) = 0 THEN NULL
        ELSE ROUND(100 * SUM(f.is_on_time) / SUM(f.is_eligible), 2)
    END AS on_time_rate_percent
FROM fact_delivery AS f
LEFT JOIN dim_route AS r ON f.route_key = r.route_key
GROUP BY r.route_id, r.route_name
ORDER BY on_time_rate_percent ASC;

-- 2. Monthly on-time performance, grouped by scheduled arrival month
SELECT
    d.calendar_year,
    d.calendar_month,
    d.month_name,
    SUM(f.is_eligible) AS eligible_deliveries,
    SUM(f.is_on_time) AS on_time_deliveries,
    CASE
        WHEN SUM(f.is_eligible) = 0 THEN NULL
        ELSE ROUND(100 * SUM(f.is_on_time) / SUM(f.is_eligible), 2)
    END AS on_time_rate_percent
FROM fact_delivery AS f
JOIN dim_date AS d ON f.date_key = d.date_key
GROUP BY d.calendar_year, d.calendar_month, d.month_name
ORDER BY d.calendar_year, d.calendar_month;

-- 3. On-time performance by driver
SELECT
    dr.driver_id,
    dr.driver_name,
    SUM(f.is_eligible) AS eligible_deliveries,
    SUM(f.is_on_time) AS on_time_deliveries,
    CASE
        WHEN SUM(f.is_eligible) = 0 THEN NULL
        ELSE ROUND(100 * SUM(f.is_on_time) / SUM(f.is_eligible), 2)
    END AS on_time_rate_percent
FROM fact_delivery AS f
LEFT JOIN dim_driver AS dr ON f.driver_key = dr.driver_key
GROUP BY dr.driver_id, dr.driver_name
ORDER BY on_time_rate_percent ASC;

-- 4. On-time performance by vehicle
SELECT
    v.vehicle_id,
    v.vehicle_label,
    v.vehicle_type,
    SUM(f.is_eligible) AS eligible_deliveries,
    SUM(f.is_on_time) AS on_time_deliveries,
    CASE
        WHEN SUM(f.is_eligible) = 0 THEN NULL
        ELSE ROUND(100 * SUM(f.is_on_time) / SUM(f.is_eligible), 2)
    END AS on_time_rate_percent
FROM fact_delivery AS f
LEFT JOIN dim_vehicle AS v ON f.vehicle_key = v.vehicle_key
GROUP BY v.vehicle_id, v.vehicle_label, v.vehicle_type
ORDER BY on_time_rate_percent ASC;

-- 5. Average late minutes across all eligible deliveries.
-- The second average is restricted to late deliveries and is labelled separately.
SELECT
    COUNT(*) AS eligible_deliveries,
    SUM(CASE WHEN late_minutes > 0 THEN 1 ELSE 0 END) AS late_deliveries,
    ROUND(AVG(late_minutes), 2) AS mean_late_minutes_per_eligible_delivery,
    ROUND(AVG(CASE WHEN late_minutes > 0 THEN late_minutes END), 2)
        AS mean_late_minutes_per_late_delivery
FROM fact_delivery
WHERE is_eligible = 1;

-- 6. Average booking-to-pickup time where both source timestamps are present.
-- Negative values remain visible and should be reviewed by the quality checks.
SELECT
    COUNT(*) AS deliveries_with_both_timestamps,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, booking_timestamp, actual_pickup_timestamp)), 2)
        AS mean_booking_to_pickup_minutes
FROM fact_delivery
WHERE booking_timestamp IS NOT NULL
  AND actual_pickup_timestamp IS NOT NULL;

-- 7. Completed deliveries excluded because an arrival timestamp is missing
SELECT
    COUNT(*) AS completed_missing_arrival_timestamp
FROM fact_delivery
WHERE delivery_status = 'COMPLETED'
  AND (scheduled_arrival_timestamp IS NULL OR actual_arrival_timestamp IS NULL);

-- 8. Delivery counts by status and punctuality eligibility
SELECT
    delivery_status,
    is_eligible,
    COUNT(*) AS delivery_count
FROM fact_delivery
GROUP BY delivery_status, is_eligible
ORDER BY delivery_status, is_eligible;

-- 9. Timestamp order checks that may need investigation
SELECT
    SUM(CASE WHEN actual_pickup_timestamp < booking_timestamp THEN 1 ELSE 0 END)
        AS pickup_before_booking,
    SUM(CASE WHEN actual_arrival_timestamp < actual_pickup_timestamp THEN 1 ELSE 0 END)
        AS arrival_before_pickup
FROM fact_delivery;

-- 10. Fact rows with unmatched dimension records
SELECT
    SUM(CASE WHEN route_key IS NULL THEN 1 ELSE 0 END) AS missing_route_match,
    SUM(CASE WHEN driver_key IS NULL THEN 1 ELSE 0 END) AS missing_driver_match,
    SUM(CASE WHEN vehicle_key IS NULL THEN 1 ELSE 0 END) AS missing_vehicle_match,
    SUM(CASE WHEN customer_key IS NULL THEN 1 ELSE 0 END) AS missing_customer_match
FROM fact_delivery;
