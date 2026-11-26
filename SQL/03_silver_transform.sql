-- Silver layer: clean and type the Bronze data for analysis.

USE swifttrans_ca1;

CREATE TABLE IF NOT EXISTS silver_deliveries (
    source_record_id VARCHAR(16) NOT NULL PRIMARY KEY,
    delivery_id VARCHAR(16) NOT NULL UNIQUE,
    booking_timestamp DATETIME,
    actual_pickup_timestamp DATETIME,
    scheduled_arrival_timestamp DATETIME,
    actual_arrival_timestamp DATETIME,
    route_id VARCHAR(10),
    driver_id VARCHAR(10),
    vehicle_id VARCHAR(10),
    customer_id VARCHAR(10),
    delivery_status VARCHAR(20) NOT NULL,
    source_updated_timestamp DATETIME,
    batch_id VARCHAR(20),
    source_file VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS silver_duplicate_audit (
    source_record_id VARCHAR(16) NOT NULL PRIMARY KEY,
    delivery_id VARCHAR(16) NOT NULL,
    selected_source_record_id VARCHAR(16) NOT NULL,
    duplicate_rank INT NOT NULL
);

CREATE TABLE IF NOT EXISTS silver_routes (
    route_id VARCHAR(10) NOT NULL PRIMARY KEY,
    route_name VARCHAR(80),
    origin_city VARCHAR(40),
    destination_city VARCHAR(40),
    planned_distance_km DECIMAL(8,2),
    planned_transit_minutes INT
);

CREATE TABLE IF NOT EXISTS silver_drivers (
    driver_id VARCHAR(10) NOT NULL PRIMARY KEY,
    driver_name VARCHAR(60),
    home_depot VARCHAR(40),
    experience_years INT
);

CREATE TABLE IF NOT EXISTS silver_vehicles (
    vehicle_id VARCHAR(10) NOT NULL PRIMARY KEY,
    vehicle_label VARCHAR(60),
    vehicle_type VARCHAR(30),
    home_depot VARCHAR(40)
);

CREATE TABLE IF NOT EXISTS silver_customers (
    customer_id VARCHAR(10) NOT NULL PRIMARY KEY,
    customer_name VARCHAR(80),
    customer_segment VARCHAR(40),
    city VARCHAR(40)
);

-- Convert timestamp text to MySQL date and time values.
-- The format is year-month-day hour:minute:second.
-- NULLIF keeps blank optional timestamps as NULL.
-- A few deliveries have two Bronze rows. ROW_NUMBER numbers each version
-- from newest to oldest. Silver keeps number 1, so each delivery appears once.

INSERT INTO silver_deliveries (
    source_record_id, delivery_id, booking_timestamp,
    actual_pickup_timestamp, scheduled_arrival_timestamp,
    actual_arrival_timestamp, route_id, driver_id, vehicle_id,
    customer_id, delivery_status, source_updated_timestamp,
    batch_id, source_file
)
SELECT UPPER(TRIM(source_record_id)), UPPER(TRIM(delivery_id)),
       STR_TO_DATE(NULLIF(booking_timestamp, ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(actual_pickup_timestamp, ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(scheduled_arrival_timestamp, ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(actual_arrival_timestamp, ''), '%Y-%m-%d %H:%i:%s'),
       NULLIF(UPPER(TRIM(route_id)), ''),
       NULLIF(UPPER(TRIM(driver_id)), ''),
       NULLIF(UPPER(TRIM(vehicle_id)), ''),
       NULLIF(UPPER(TRIM(customer_id)), ''),
       UPPER(TRIM(delivery_status)),
       STR_TO_DATE(NULLIF(source_updated_timestamp, ''), '%Y-%m-%d %H:%i:%s'),
       batch_id, source_file
FROM (
    SELECT source_record_id, delivery_id, booking_timestamp,
           actual_pickup_timestamp, scheduled_arrival_timestamp,
           actual_arrival_timestamp, route_id, driver_id, vehicle_id,
           customer_id, delivery_status, source_updated_timestamp,
           batch_id, source_file,
           ROW_NUMBER() OVER (
               PARTITION BY UPPER(TRIM(delivery_id))
               ORDER BY source_updated_timestamp DESC, UPPER(TRIM(source_record_id)) ASC
           ) AS delivery_rank
    FROM bronze_deliveries
    WHERE NULLIF(TRIM(delivery_id), '') IS NOT NULL
) AS ranked_deliveries
WHERE delivery_rank = 1;

-- Keep a simple record of the 20 older delivery rows that were not selected.
-- Each duplicate appears twice in this dataset, so the older row has rank 2.
INSERT INTO silver_duplicate_audit (
    source_record_id, delivery_id, selected_source_record_id, duplicate_rank
)
SELECT UPPER(TRIM(bronze.source_record_id)),
       UPPER(TRIM(bronze.delivery_id)), silver.source_record_id, 2
FROM bronze_deliveries AS bronze
JOIN silver_deliveries AS silver
    ON UPPER(TRIM(bronze.delivery_id)) = silver.delivery_id
WHERE UPPER(TRIM(bronze.source_record_id)) <> silver.source_record_id;

-- Convert the text numbers in Bronze to numbers in Silver.
INSERT INTO silver_routes (
    route_id, route_name, origin_city, destination_city,
    planned_distance_km, planned_transit_minutes
)
SELECT UPPER(TRIM(route_id)), route_name, origin_city, destination_city,
       CAST(planned_distance_km AS DECIMAL(8,2)),
       CAST(planned_transit_minutes AS UNSIGNED)
FROM bronze_routes;

INSERT INTO silver_drivers (
    driver_id, driver_name, home_depot, experience_years
)
SELECT UPPER(TRIM(driver_id)), driver_name, home_depot,
       CAST(experience_years AS UNSIGNED)
FROM bronze_drivers;

INSERT INTO silver_vehicles (
    vehicle_id, vehicle_label, vehicle_type, home_depot
)
SELECT UPPER(TRIM(vehicle_id)), vehicle_label, vehicle_type, home_depot
FROM bronze_vehicles;

INSERT INTO silver_customers (
    customer_id, customer_name, customer_segment, city
)
SELECT UPPER(TRIM(customer_id)), customer_name, customer_segment, city
FROM bronze_customers;

SELECT table_name FROM information_schema.tables WHERE table_schema = 'swifttrans_ca1' ORDER BY table_name;