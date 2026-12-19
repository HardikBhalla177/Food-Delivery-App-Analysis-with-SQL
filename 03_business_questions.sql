-- =====================================================================
-- Swaad Express - File 3 of 3: business questions
-- Run this file AFTER files 1 and 2. Every query works on MySQL 8.0.
-- Only Delivered orders count as sales. Cancelled orders are used only
-- to study cancellations.
-- =====================================================================

USE swaad_express;

-- ---------------------------------------------------------------------
-- STEP 0. Make a VIEW to save typing
-- Many questions need the money value of each order. The value is spread
-- over many rows in order_items, so we add it up once in a VIEW.
--   food_value  = total of (quantity x item_price) for the order
--   bill_amount = food_value - discount_amount + delivery_fee
--                 (what the customer actually paid)
-- A view is a saved query. We can use it like a table.
CREATE OR REPLACE VIEW order_summary AS
SELECT o.order_id,
       o.customer_id,
       o.restaurant_id,
       o.partner_id,
       o.order_datetime,
       o.order_status,
       o.payment_method,
       o.coupon_code,
       o.discount_amount,
       o.delivery_fee,
       o.delivery_time_mins,
       o.customer_rating,
       SUM(oi.quantity * oi.item_price) AS food_value,
       SUM(oi.quantity * oi.item_price) - o.discount_amount + o.delivery_fee
           AS bill_amount
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id;


-- =====================================================================
-- PART A - BASIC QUERIES (SELECT, WHERE, ORDER BY, LIMIT, GROUP BY)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q01. Which pure-veg restaurants have a rating of 4.0 or more?
-- SQL used: WHERE with AND, ORDER BY
SELECT restaurant_name, city, cuisine, rating, avg_cost_for_two
FROM restaurants
WHERE is_pure_veg = 'Yes'
  AND rating >= 4.0
ORDER BY rating DESC, restaurant_name;

-- ---------------------------------------------------------------------
-- Q02. What are the 10 most expensive dishes on the app?
-- SQL used: ORDER BY ... DESC, LIMIT
SELECT item_name, category, price, restaurant_id
FROM menu_items
ORDER BY price DESC, item_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q03. How many orders were delivered and cancelled, and what is the cancellation rate?
-- SQL used: COUNT, SUM with CASE, ROUND
SELECT COUNT(*) AS total_orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
       SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
       ROUND(SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cancellation_rate_pct
FROM orders;

-- ---------------------------------------------------------------------
-- Q04. What are the total food sales, discounts, delivery fees and the average bill?
-- SQL used: SUM, AVG on the order_summary view
SELECT COUNT(*)                 AS delivered_orders,
       SUM(food_value)          AS total_food_sales,
       SUM(discount_amount)     AS total_discount,
       SUM(delivery_fee)        AS total_delivery_fees,
       SUM(bill_amount)         AS total_paid_by_customers,
       ROUND(AVG(bill_amount))  AS avg_bill_amount
FROM order_summary
WHERE order_status = 'Delivered';

-- ---------------------------------------------------------------------
-- Q05. How do customers pay, and which payment method has the most cancellations?
-- SQL used: GROUP BY, subquery for the total
SELECT payment_method,
       COUNT(*) AS total_orders,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 1) AS share_pct,
       ROUND(SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cancellation_rate_pct
FROM orders
GROUP BY payment_method
ORDER BY total_orders DESC;


-- =====================================================================
-- PART B - JOINS
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q06. Which city brings the most orders and food sales?
-- SQL used: JOIN orders with restaurants, GROUP BY
SELECT r.city,
       COUNT(*)                  AS delivered_orders,
       SUM(s.food_value)         AS food_sales,
       ROUND(AVG(s.bill_amount)) AS avg_bill_amount
FROM order_summary s
JOIN restaurants r ON r.restaurant_id = s.restaurant_id
WHERE s.order_status = 'Delivered'
GROUP BY r.city
ORDER BY food_sales DESC;

-- ---------------------------------------------------------------------
-- Q07. Which city has the slowest delivery, and how happy are customers there?
-- SQL used: JOIN, AVG (AVG skips NULL values)
SELECT r.city,
       ROUND(AVG(o.delivery_time_mins), 1) AS avg_delivery_mins,
       ROUND(AVG(o.customer_rating), 2)    AS avg_customer_rating,
       COUNT(o.customer_rating)            AS rated_orders
FROM orders o
JOIN restaurants r ON r.restaurant_id = o.restaurant_id
WHERE o.order_status = 'Delivered'
GROUP BY r.city
ORDER BY avg_delivery_mins DESC;

-- ---------------------------------------------------------------------
-- Q08. Which cuisines sell the most, and what share of sales does each have?
-- SQL used: JOIN, GROUP BY, subquery for the share
SELECT r.cuisine,
       COUNT(*)          AS delivered_orders,
       SUM(s.food_value) AS food_sales,
       ROUND(SUM(s.food_value) * 100.0 /
             (SELECT SUM(food_value) FROM order_summary WHERE order_status = 'Delivered'), 1) AS share_pct
FROM order_summary s
JOIN restaurants r ON r.restaurant_id = s.restaurant_id
WHERE s.order_status = 'Delivered'
GROUP BY r.cuisine
ORDER BY food_sales DESC;

-- ---------------------------------------------------------------------
-- Q09. Which restaurants are both popular (more than 150 delivered orders) and well rated (4.2 or more)?
-- SQL used: WHERE filters rows, HAVING filters groups
SELECT r.restaurant_name, r.city, r.cuisine, r.rating,
       COUNT(*) AS delivered_orders
FROM orders o
JOIN restaurants r ON r.restaurant_id = o.restaurant_id
WHERE o.order_status = 'Delivered'
  AND r.rating >= 4.2
GROUP BY r.restaurant_id, r.restaurant_name, r.city, r.cuisine, r.rating
HAVING COUNT(*) > 150
ORDER BY delivered_orders DESC;

-- ---------------------------------------------------------------------
-- Q10. Which are the top 10 restaurants by food sales?
-- SQL used: JOIN, GROUP BY, ORDER BY, LIMIT
SELECT r.restaurant_name, r.city, r.cuisine,
       COUNT(*)          AS delivered_orders,
       SUM(s.food_value) AS food_sales
FROM order_summary s
JOIN restaurants r ON r.restaurant_id = s.restaurant_id
WHERE s.order_status = 'Delivered'
GROUP BY r.restaurant_id, r.restaurant_name, r.city, r.cuisine
ORDER BY food_sales DESC, r.restaurant_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q11. Which 10 dishes are ordered most often?
-- SQL used: JOIN three tables
SELECT m.item_name,
       COUNT(*)                         AS times_ordered,
       SUM(oi.quantity)                 AS pieces_sold,
       SUM(oi.quantity * oi.item_price) AS food_sales
FROM order_items oi
JOIN orders o     ON o.order_id = oi.order_id
JOIN menu_items m ON m.item_id  = oi.item_id
WHERE o.order_status = 'Delivered'
GROUP BY m.item_name
ORDER BY times_ordered DESC, m.item_name
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q12. What share of food sales comes from veg and non-veg dishes?
-- SQL used: CASE to make labels, JOIN, subquery
SELECT CASE WHEN m.is_veg = 'Yes' THEN 'Veg' ELSE 'Non-Veg' END AS food_type,
       SUM(oi.quantity * oi.item_price) AS food_sales,
       ROUND(SUM(oi.quantity * oi.item_price) * 100.0 /
             (SELECT SUM(oi2.quantity * oi2.item_price)
              FROM order_items oi2
              JOIN orders o2 ON o2.order_id = oi2.order_id
              WHERE o2.order_status = 'Delivered'), 1) AS share_pct
FROM order_items oi
JOIN orders o     ON o.order_id = oi.order_id
JOIN menu_items m ON m.item_id  = oi.item_id
WHERE o.order_status = 'Delivered'
GROUP BY food_type
ORDER BY food_sales DESC;

-- ---------------------------------------------------------------------
-- Q13. Which menu category (starter, main course, dessert...) sells the most?
-- SQL used: JOIN, GROUP BY
SELECT m.category,
       SUM(oi.quantity)                 AS pieces_sold,
       SUM(oi.quantity * oi.item_price) AS food_sales
FROM order_items oi
JOIN orders o     ON o.order_id = oi.order_id
JOIN menu_items m ON m.item_id  = oi.item_id
WHERE o.order_status = 'Delivered'
GROUP BY m.category
ORDER BY food_sales DESC;

-- ---------------------------------------------------------------------
-- Q14. Who are the top 5 customers by total amount spent?
-- SQL used: JOIN customers, GROUP BY, LIMIT
SELECT c.customer_name, c.city, c.is_plus_member,
       COUNT(*)           AS delivered_orders,
       SUM(s.bill_amount) AS total_spent
FROM order_summary s
JOIN customers c ON c.customer_id = s.customer_id
WHERE s.order_status = 'Delivered'
GROUP BY c.customer_id, c.customer_name, c.city, c.is_plus_member
ORDER BY total_spent DESC, c.customer_id
LIMIT 5;

-- ---------------------------------------------------------------------
-- Q15. Who are the 10 busiest delivery partners, and how fast are they?
-- SQL used: JOIN delivery_partners, GROUP BY, LIMIT
SELECT p.partner_name, p.city, p.vehicle_type,
       COUNT(*)                            AS deliveries,
       ROUND(AVG(o.delivery_time_mins), 1) AS avg_delivery_mins,
       ROUND(AVG(o.customer_rating), 2)    AS avg_customer_rating
FROM orders o
JOIN delivery_partners p ON p.partner_id = o.partner_id
WHERE o.order_status = 'Delivered'
GROUP BY p.partner_id, p.partner_name, p.city, p.vehicle_type
ORDER BY deliveries DESC, avg_delivery_mins, p.partner_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q16. Does the vehicle type change the delivery time?
-- SQL used: JOIN, GROUP BY, AVG
SELECT p.vehicle_type,
       COUNT(DISTINCT p.partner_id)        AS partners,
       COUNT(*)                            AS deliveries,
       ROUND(AVG(o.delivery_time_mins), 1) AS avg_delivery_mins,
       ROUND(AVG(o.customer_rating), 2)    AS avg_customer_rating
FROM orders o
JOIN delivery_partners p ON p.partner_id = o.partner_id
WHERE o.order_status = 'Delivered'
GROUP BY p.vehicle_type
ORDER BY avg_delivery_mins;


-- =====================================================================
-- PART C - DATE AND TIME FUNCTIONS
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q17. How did orders and food sales change month by month?
-- SQL used: DATE_FORMAT, MONTHNAME, CASE inside SUM
SELECT DATE_FORMAT(order_datetime, '%Y-%m') AS month,
       MONTHNAME(MIN(order_datetime))       AS month_name,
       COUNT(*)                             AS total_orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN food_value ELSE 0 END) AS food_sales
FROM order_summary
GROUP BY month
ORDER BY month;

-- ---------------------------------------------------------------------
-- Q18. Which day of the week gets the most orders?
-- SQL used: DAYNAME, DAYOFWEEK, COUNT(DISTINCT ...)
SELECT DAYNAME(order_datetime) AS day_name,
       COUNT(*)                AS total_orders,
       ROUND(COUNT(*) / COUNT(DISTINCT DATE(order_datetime)), 1) AS avg_orders_per_day
FROM orders
GROUP BY DAYOFWEEK(order_datetime), DAYNAME(order_datetime)
ORDER BY DAYOFWEEK(order_datetime);

-- ---------------------------------------------------------------------
-- Q19. At what time of day do people order the most?
-- SQL used: HOUR, CASE to make time groups
SELECT CASE
           WHEN HOUR(order_datetime) BETWEEN 7  AND 10 THEN 'Breakfast (7-11 am)'
           WHEN HOUR(order_datetime) BETWEEN 11 AND 15 THEN 'Lunch (11 am-4 pm)'
           WHEN HOUR(order_datetime) BETWEEN 16 AND 18 THEN 'Evening snacks (4-7 pm)'
           WHEN HOUR(order_datetime) BETWEEN 19 AND 22 THEN 'Dinner (7-11 pm)'
           ELSE 'Late night (11 pm-7 am)'
       END AS meal_time,
       COUNT(*) AS total_orders,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 1) AS share_pct
FROM orders
GROUP BY meal_time
ORDER BY total_orders DESC;


-- =====================================================================
-- PART D - CASE, SUBQUERIES AND LEFT JOIN
-- =====================================================================

-- ---------------------------------------------------------------------
-- Q20. Do customers give lower ratings when delivery is slow?
-- SQL used: CASE groups, AVG
SELECT CASE
           WHEN delivery_time_mins < 30  THEN '1. Under 30 mins'
           WHEN delivery_time_mins <= 45 THEN '2. 30 to 45 mins'
           ELSE '3. Over 45 mins'
       END AS delivery_speed,
       COUNT(*)                      AS delivered_orders,
       ROUND(AVG(customer_rating), 2) AS avg_customer_rating
FROM orders
WHERE order_status = 'Delivered'
  AND delivery_time_mins IS NOT NULL
GROUP BY delivery_speed
ORDER BY delivery_speed;

-- ---------------------------------------------------------------------
-- Q21. Do orders with a coupon have a bigger food value?
-- SQL used: CASE with IS NULL, AVG
SELECT CASE WHEN coupon_code IS NULL THEN 'No coupon' ELSE 'Used a coupon' END AS coupon_use,
       COUNT(*)                     AS delivered_orders,
       ROUND(AVG(food_value))       AS avg_food_value,
       ROUND(AVG(discount_amount))  AS avg_discount
FROM order_summary
WHERE order_status = 'Delivered'
GROUP BY coupon_use;

-- ---------------------------------------------------------------------
-- Q22. How many customers signed up but never placed an order? (city-wise)
-- SQL used: LEFT JOIN ... WHERE ... IS NULL
SELECT c.city,
       COUNT(*) AS never_ordered
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
GROUP BY c.city
ORDER BY never_ordered DESC;

-- ---------------------------------------------------------------------
-- Q23. How many customers ordered only once, and how many came back?
-- SQL used: Subquery in FROM (derived table)
SELECT CASE WHEN t.order_count = 1 THEN 'One-time customer' ELSE 'Repeat customer' END AS customer_type,
       COUNT(*)                   AS customers,
       ROUND(AVG(t.order_count), 1) AS avg_delivered_orders
FROM (SELECT customer_id, COUNT(*) AS order_count
      FROM orders
      WHERE order_status = 'Delivered'
      GROUP BY customer_id) AS t
GROUP BY customer_type;

-- ---------------------------------------------------------------------
-- Q24. Which restaurants are rated higher than the average of their own city?
-- SQL used: Correlated subquery
SELECT r.restaurant_name, r.city, r.rating,
       (SELECT ROUND(AVG(r2.rating), 2)
        FROM restaurants r2
        WHERE r2.city = r.city) AS city_avg_rating
FROM restaurants r
WHERE r.rating > (SELECT AVG(r2.rating)
                  FROM restaurants r2
                  WHERE r2.city = r.city)
ORDER BY r.city, r.rating DESC, r.restaurant_name;

-- ---------------------------------------------------------------------
-- Q25. Do Swaad Plus members order more often than other customers?
-- SQL used: JOIN, COUNT(DISTINCT ...), GROUP BY
SELECT c.is_plus_member,
       COUNT(DISTINCT c.customer_id) AS customers_who_ordered,
       COUNT(*)                      AS delivered_orders,
       ROUND(COUNT(*) / COUNT(DISTINCT c.customer_id), 1) AS orders_per_customer,
       ROUND(AVG(s.bill_amount))     AS avg_bill_amount,
       ROUND(AVG(s.delivery_fee))    AS avg_delivery_fee
FROM order_summary s
JOIN customers c ON c.customer_id = s.customer_id
WHERE s.order_status = 'Delivered'
GROUP BY c.is_plus_member;
