-- =====================================================================
-- Swaad Express - File 2 of 3: data checks and cleaning
-- Run this file AFTER 01_swaad_express_database.sql, and BEFORE file 3.
-- =====================================================================

USE swaad_express;

-- MySQL Workbench has a 'safe update mode' that stops UPDATE statements
-- without a key column in WHERE. We switch it off for this file only.
SET SQL_SAFE_UPDATES = 0;

-- ---------------------------------------------------------------------
-- C1. Check the city names in the customers table
-- GROUP BY shows every different spelling. 'Bangalore', 'New Delhi', 'Bombay', 'Hyd' and
-- names with extra spaces are problems.
SELECT city, COUNT(*) AS customers
FROM customers
GROUP BY city
ORDER BY city;

-- ---------------------------------------------------------------------
-- C2. Remove extra spaces from city names
-- TRIM() removes spaces at the start and the end of the text.
UPDATE customers
SET city = TRIM(city);

-- ---------------------------------------------------------------------
-- C3. Change old and short city names to the standard names
-- CASE checks each value and gives the new name. ELSE city keeps all correct names as
-- they are.
UPDATE customers
SET city = CASE city
               WHEN 'Bangalore' THEN 'Bengaluru'
               WHEN 'New Delhi' THEN 'Delhi'
               WHEN 'Bombay'    THEN 'Mumbai'
               WHEN 'Hyd'       THEN 'Hyderabad'
               ELSE city
           END;

-- ---------------------------------------------------------------------
-- C4. Check the city names again
-- Now there should be exactly 5 cities.
SELECT city, COUNT(*) AS customers
FROM customers
GROUP BY city
ORDER BY city;

-- ---------------------------------------------------------------------
-- C5. Find customer names with extra spaces
-- If a name is not equal to its trimmed version, it has extra spaces.
SELECT COUNT(*) AS names_with_extra_spaces
FROM customers
WHERE customer_name <> TRIM(customer_name);

-- ---------------------------------------------------------------------
-- C6. Remove extra spaces from customer names
UPDATE customers
SET customer_name = TRIM(customer_name);

-- ---------------------------------------------------------------------
-- C7. Find impossible delivery times
-- A delivery cannot take 0 minutes, and 999 minutes is a system error. Real times here
-- are between 12 and 95 minutes.
SELECT order_id, order_status, delivery_time_mins
FROM orders
WHERE delivery_time_mins = 0 OR delivery_time_mins > 180
ORDER BY order_id;

-- ---------------------------------------------------------------------
-- C8. Make impossible delivery times NULL (unknown)
-- We do not know the real time, so NULL is the honest value. AVG() ignores NULL, so
-- these orders will not spoil the average delivery time.
UPDATE orders
SET delivery_time_mins = NULL
WHERE delivery_time_mins = 0 OR delivery_time_mins > 180;

-- ---------------------------------------------------------------------
-- C9. Count delivered orders that have no rating
-- COUNT(*) counts all rows, but COUNT(column) skips NULL values. The difference is the
-- number of orders with no rating. These are kept as NULL, because the customer simply
-- did not rate.
SELECT COUNT(*)                       AS delivered_orders,
       COUNT(customer_rating)         AS rated_orders,
       COUNT(*) - COUNT(customer_rating) AS not_rated
FROM orders
WHERE order_status = 'Delivered';

-- ---------------------------------------------------------------------
-- C10. Find restaurants that have no rating yet
-- These are new restaurants. IFNULL() shows the word 'New' instead of an empty value,
-- only in the output.
SELECT restaurant_id, restaurant_name, city, IFNULL(rating, 'New') AS rating
FROM restaurants
WHERE rating IS NULL;

-- ---------------------------------------------------------------------
-- C11. Check that cancelled orders have no delivery partner and no delivery time
-- This is expected: a cancelled order was never delivered.
SELECT order_status,
       COUNT(*)                  AS orders,
       COUNT(partner_id)         AS with_partner,
       COUNT(delivery_time_mins) AS with_delivery_time
FROM orders
GROUP BY order_status;

-- Switch safe update mode back on.
SET SQL_SAFE_UPDATES = 1;
