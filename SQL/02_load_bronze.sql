-- SwiftTrans CA1: load the supplied CSV files into the raw Bronze tables.

USE swifttrans_ca1;

-- Read each CSV file from the local computer and load its columns into Bronze.

-- Import delivery events and their source details.
LOAD DATA LOCAL INFILE 'data/deliveries.csv'
INTO TABLE bronze_deliveries
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(source_record_id, delivery_id, booking_timestamp, actual_pickup_timestamp,
 scheduled_arrival_timestamp, actual_arrival_timestamp, route_id, driver_id,
 vehicle_id, customer_id, delivery_status, source_updated_timestamp, batch_id,
 source_file);

-- Import the route reference file.
LOAD DATA LOCAL INFILE 'data/routes.csv'
INTO TABLE bronze_routes
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(route_id, route_name, origin_city, destination_city, planned_distance_km,
 planned_transit_minutes)
SET source_file = 'routes.csv';

-- Import the driver reference file.
LOAD DATA LOCAL INFILE 'data/drivers.csv'
INTO TABLE bronze_drivers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(driver_id, driver_name, home_depot, experience_years)
SET source_file = 'drivers.csv';

-- Import the vehicle reference file.
LOAD DATA LOCAL INFILE 'data/vehicles.csv'
INTO TABLE bronze_vehicles
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(vehicle_id, vehicle_label, vehicle_type, home_depot)
SET source_file = 'vehicles.csv';

-- Import the customer reference file.
LOAD DATA LOCAL INFILE 'data/customers.csv'
INTO TABLE bronze_customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(customer_id, customer_name, customer_segment, city)
SET source_file = 'customers.csv';


-- Check imported row counts and distinct IDs to confirm that each file loaded.

SELECT 'deliveries' AS table_name,
       COUNT(*) AS source_rows,
       COUNT(DISTINCT source_record_id) AS distinct_source_ids,
       COUNT(DISTINCT delivery_id) AS distinct_business_ids
FROM bronze_deliveries
UNION ALL
SELECT 'routes', COUNT(*), COUNT(DISTINCT route_id), COUNT(DISTINCT route_id)
FROM bronze_routes
UNION ALL
SELECT 'drivers', COUNT(*), COUNT(DISTINCT driver_id), COUNT(DISTINCT driver_id)
FROM bronze_drivers
UNION ALL
SELECT 'vehicles', COUNT(*), COUNT(DISTINCT vehicle_id), COUNT(DISTINCT vehicle_id)
FROM bronze_vehicles
UNION ALL
SELECT 'customers', COUNT(*), COUNT(DISTINCT customer_id), COUNT(DISTINCT customer_id)
FROM bronze_customers;
