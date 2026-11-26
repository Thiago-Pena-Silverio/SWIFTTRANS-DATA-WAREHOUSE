-- Gold layer: one fact table and five simple dimensions.

USE swifttrans_ca1;

-- Date dimension uses the scheduled arrival date for monthly reporting.
CREATE TABLE IF NOT EXISTS dim_date (
    date_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    date_value DATE NOT NULL UNIQUE,
    calendar_year INT NOT NULL,
    calendar_month INT NOT NULL,
    month_name VARCHAR(12) NOT NULL,
    day_of_month INT NOT NULL,
    day_of_week VARCHAR(12) NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_route (
    route_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    route_id VARCHAR(10) NOT NULL UNIQUE,
    route_name VARCHAR(80),
    origin_city VARCHAR(40),
    destination_city VARCHAR(40),
    planned_distance_km DECIMAL(8,2),
    planned_transit_minutes INT
);

CREATE TABLE IF NOT EXISTS dim_driver (
    driver_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    driver_id VARCHAR(10) NOT NULL UNIQUE,
    driver_name VARCHAR(60),
    home_depot VARCHAR(40),
    experience_years INT
);

CREATE TABLE IF NOT EXISTS dim_vehicle (
    vehicle_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    vehicle_id VARCHAR(10) NOT NULL UNIQUE,
    vehicle_label VARCHAR(60),
    vehicle_type VARCHAR(30),
    home_depot VARCHAR(40)
);

CREATE TABLE IF NOT EXISTS dim_customer (
    customer_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    customer_id VARCHAR(10) NOT NULL UNIQUE,
    customer_name VARCHAR(80),
    customer_segment VARCHAR(40),
    city VARCHAR(40)
);

-- One row in the fact table represents one delivery.
CREATE TABLE IF NOT EXISTS fact_delivery (
    delivery_key INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    delivery_id VARCHAR(16) NOT NULL UNIQUE,
    source_record_id VARCHAR(16) NOT NULL,
    date_key INT,
    route_key INT,
    driver_key INT,
    vehicle_key INT,
    customer_key INT,
    delivery_status VARCHAR(20) NOT NULL,
    booking_timestamp DATETIME,
    actual_pickup_timestamp DATETIME,
    scheduled_arrival_timestamp DATETIME,
    actual_arrival_timestamp DATETIME,
    is_eligible TINYINT NOT NULL,
    is_on_time TINYINT,
    arrival_variance_minutes INT,
    late_minutes INT,
    batch_id VARCHAR(20),
    source_file VARCHAR(50),
    FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (route_key) REFERENCES dim_route(route_key),
    FOREIGN KEY (driver_key) REFERENCES dim_driver(driver_key),
    FOREIGN KEY (vehicle_key) REFERENCES dim_vehicle(vehicle_key),
    FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key)
);

-- Load the date dimension from scheduled arrival dates.
INSERT INTO dim_date (
    date_value, calendar_year, calendar_month, month_name,
    day_of_month, day_of_week
)
SELECT DISTINCT DATE(scheduled_arrival_timestamp),
       YEAR(scheduled_arrival_timestamp),
       MONTH(scheduled_arrival_timestamp),
       MONTHNAME(scheduled_arrival_timestamp),
       DAY(scheduled_arrival_timestamp),
       DAYNAME(scheduled_arrival_timestamp)
FROM silver_deliveries
WHERE scheduled_arrival_timestamp IS NOT NULL;

INSERT INTO dim_route (
    route_id, route_name, origin_city, destination_city,
    planned_distance_km, planned_transit_minutes
)
SELECT route_id, route_name, origin_city, destination_city,
       planned_distance_km, planned_transit_minutes
FROM silver_routes;

INSERT INTO dim_driver (driver_id, driver_name, home_depot, experience_years)
SELECT driver_id, driver_name, home_depot, experience_years
FROM silver_drivers;

INSERT INTO dim_vehicle (vehicle_id, vehicle_label, vehicle_type, home_depot)
SELECT vehicle_id, vehicle_label, vehicle_type, home_depot
FROM silver_vehicles;

INSERT INTO dim_customer (customer_id, customer_name, customer_segment, city)
SELECT customer_id, customer_name, customer_segment, city
FROM silver_customers;

-- Keep every delivery. A delivery is eligible only when it is completed and
-- both scheduled and actual arrival timestamps are present.
INSERT INTO fact_delivery (
    delivery_id, source_record_id, date_key, route_key, driver_key,
    vehicle_key, customer_key, delivery_status, booking_timestamp,
    actual_pickup_timestamp, scheduled_arrival_timestamp,
    actual_arrival_timestamp, is_eligible, is_on_time,
    arrival_variance_minutes, late_minutes, batch_id, source_file
)
SELECT d.delivery_id, d.source_record_id, dt.date_key, r.route_key,
       dr.driver_key, v.vehicle_key, c.customer_key, d.delivery_status,
       d.booking_timestamp, d.actual_pickup_timestamp,
       d.scheduled_arrival_timestamp, d.actual_arrival_timestamp,
       CASE
           WHEN d.delivery_status = 'COMPLETED'
            AND d.scheduled_arrival_timestamp IS NOT NULL
            AND d.actual_arrival_timestamp IS NOT NULL THEN 1
           ELSE 0
       END AS is_eligible,
       CASE
           WHEN d.delivery_status = 'COMPLETED'
            AND d.scheduled_arrival_timestamp IS NOT NULL
            AND d.actual_arrival_timestamp IS NOT NULL
            AND d.actual_arrival_timestamp <= d.scheduled_arrival_timestamp THEN 1
           WHEN d.delivery_status = 'COMPLETED'
            AND d.scheduled_arrival_timestamp IS NOT NULL
            AND d.actual_arrival_timestamp IS NOT NULL THEN 0
           ELSE NULL
       END AS is_on_time,
       CASE
           WHEN d.delivery_status = 'COMPLETED'
            AND d.scheduled_arrival_timestamp IS NOT NULL
            AND d.actual_arrival_timestamp IS NOT NULL
           THEN TIMESTAMPDIFF(MINUTE, d.scheduled_arrival_timestamp, d.actual_arrival_timestamp)
           ELSE NULL
       END AS arrival_variance_minutes,
       CASE
           WHEN d.delivery_status = 'COMPLETED'
            AND d.scheduled_arrival_timestamp IS NOT NULL
            AND d.actual_arrival_timestamp IS NOT NULL
           THEN GREATEST(0, TIMESTAMPDIFF(MINUTE, d.scheduled_arrival_timestamp, d.actual_arrival_timestamp))
           ELSE NULL
       END AS late_minutes,
       d.batch_id, d.source_file
FROM silver_deliveries AS d
LEFT JOIN dim_date AS dt
    ON DATE(d.scheduled_arrival_timestamp) = dt.date_value
LEFT JOIN dim_route AS r
    ON d.route_id = r.route_id
LEFT JOIN dim_driver AS dr
    ON d.driver_id = dr.driver_id
LEFT JOIN dim_vehicle AS v
    ON d.vehicle_id = v.vehicle_id
LEFT JOIN dim_customer AS c
    ON d.customer_id = c.customer_id;

-- Basic checks: table counts and eligible/on-time totals.
SELECT 'fact_delivery' AS table_name, COUNT(*) AS row_count FROM fact_delivery
UNION ALL SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL SELECT 'dim_route', COUNT(*) FROM dim_route
UNION ALL SELECT 'dim_driver', COUNT(*) FROM dim_driver
UNION ALL SELECT 'dim_vehicle', COUNT(*) FROM dim_vehicle
UNION ALL SELECT 'dim_customer', COUNT(*) FROM dim_customer;

SELECT is_eligible, is_on_time, COUNT(*) AS delivery_count
FROM fact_delivery
GROUP BY is_eligible, is_on_time
ORDER BY is_eligible, is_on_time;
