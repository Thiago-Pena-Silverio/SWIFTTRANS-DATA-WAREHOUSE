-- SwiftTrans CA1: create the raw Bronze tables.
-- Bronze keeps the supplied values as text so the original values are preserved.

CREATE DATABASE IF NOT EXISTS swifttrans_ca1
    CHARACTER SET utf8mb4;

USE swifttrans_ca1;

-- Create one Bronze table for deliveries and one for each reference file.

-- Raw delivery events, including source row and batch details.
CREATE TABLE IF NOT EXISTS bronze_deliveries (
    source_record_id VARCHAR(255) NOT NULL PRIMARY KEY,
    delivery_id VARCHAR(255),
    booking_timestamp VARCHAR(255),
    actual_pickup_timestamp VARCHAR(255),
    scheduled_arrival_timestamp VARCHAR(255),
    actual_arrival_timestamp VARCHAR(255),
    route_id VARCHAR(255),
    driver_id VARCHAR(255),
    vehicle_id VARCHAR(255),
    customer_id VARCHAR(255),
    delivery_status VARCHAR(255),
    source_updated_timestamp VARCHAR(255),
    batch_id VARCHAR(255),
    source_file VARCHAR(255)
);

-- Raw route descriptions and planned route measures.
CREATE TABLE IF NOT EXISTS bronze_routes (
    route_id VARCHAR(255),
    route_name VARCHAR(255),
    origin_city VARCHAR(255),
    destination_city VARCHAR(255),
    planned_distance_km VARCHAR(255),
    planned_transit_minutes VARCHAR(255),
    source_file VARCHAR(255)
);

-- Raw driver descriptions.
CREATE TABLE IF NOT EXISTS bronze_drivers (
    driver_id VARCHAR(255),
    driver_name VARCHAR(255),
    home_depot VARCHAR(255),
    experience_years VARCHAR(255),
    source_file VARCHAR(255)
);

-- Raw vehicle descriptions.
CREATE TABLE IF NOT EXISTS bronze_vehicles (
    vehicle_id VARCHAR(255),
    vehicle_label VARCHAR(255),
    vehicle_type VARCHAR(255),
    home_depot VARCHAR(255),
    source_file VARCHAR(255)
);

-- Raw customer descriptions.
CREATE TABLE IF NOT EXISTS bronze_customers (
    customer_id VARCHAR(255),
    customer_name VARCHAR(255),
    customer_segment VARCHAR(255),
    city VARCHAR(255),
    source_file VARCHAR(255)
);
