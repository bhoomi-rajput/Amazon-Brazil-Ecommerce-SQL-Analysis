select * from amazon_brazil.orders
select * from amazon_brazil.customers
select * from amazon_brazil.order_items
select * from amazon_brazil.product
select * from amazon_brazil.payments
select * from amazon_brazil.sellers

--ANALYSIS 1

--1 Round the average payment values to integer (no decimal) for each payment type and 
--- display the results sorted in ascending order.
SELECT payment_type, ROUND(AVG(payment_value)) AS rounded_avg_payment
FROM amazon_brazil.payments 
GROUP BY payment_type
ORDER BY rounded_avg_payment ASC;
---------------------------------------------------------------------------------------

--2 Calculate the percentage of total orders for each payment type,
--- rounded to one decimal place, and display them in descending order.
SELECT payment_type, ROUND ( Count(DISTINCT order_id) * 100.0 / (SELECT COUNT(DISTINCT order_id) FROM amazon_brazil.payments),1 ) 
AS percentage_orders
FROM amazon_brazil.payments 
GROUP BY payment_type
ORDER BY percentage_orders DESC;
---------------------------------------------------------------------------------------

--3 Identify all products priced between 100 and 500 BRL that contain the word 'Smart' in their name.
--- Display these products, sorted by price in descending order.
SELECT DISTINCT p.product_id, oi.price
FROM amazon_brazil.order_items oi
JOIN amazon_brazil.product p
ON oi.product_id = p.product_id
WHERE oi.price BETWEEN 100 AND 500
AND p.product_category_name ILIKE '%Smart%'
ORDER BY oi.price DESC;
----------------------------------------------------------------------------------------

--4  Determine the top 3 months with the highest total sales value, rounded to the nearest integer.
SELECT TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS month, ROUND(SUM(oi.price)) AS total_sales
FROM amazon_brazil.orders o
JOIN amazon_brazil.order_items oi
    ON o.order_id = oi.order_id
GROUP BY TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM')
ORDER BY total_sales DESC
LIMIT 3;

----------------------------------------------------------------------------------------

--5 Find categories where the difference between the maximum and minimum product prices is greater than 500 BRL.
SELECT p.product_category_name, MAX(oi.price) - MIN(oi.price) AS price_difference
FROM amazon_brazil.product p
JOIN amazon_brazil.order_items oi
ON p.product_id = oi.product_id
GROUP BY p.product_category_name
HAVING MAX(oi.price) - MIN(oi.price) > 500
ORDER BY price_difference DESC;
----------------------------------------------------------------------------------------

--6 Identify the payment types with the least variance in transaction amounts,
--- sorting by the smallest standard deviation first.
SELECT payment_type, ROUND(STDDEV(payment_value), 3) AS std_deviation
FROM amazon_brazil.payments
GROUP BY payment_type
ORDER BY std_deviation ASC;
----------------------------------------------------------------------------------------

--7 Retrieve the list of products where the product category name is missing or contains only a single character.
SELECT product_id, product_category_name 
FROM amazon_brazil.product 
WHERE product_category_name IS NULL 
OR LENGTH(TRIM(product_category_name)) <= 1;
-------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------

--ANALYSIS 2

--1 Segment order values into three ranges: orders less than 200 BRL, between 200 and 1000 BRL,and over 1000 BRL.
-- Calculate the count of each payment type within these ranges and display the results in descending order of count
SELECT payment_type, COUNT(payment_type) AS count,
CASE 
   WHEN order_value < 200 THEN 'low'
   WHEN order_value BETWEEN 200 AND 1000 THEN 'medium'
   WHEN order_value > 1000 THEN 'high'
   END AS order_value_segment
FROM
(SELECT payment_value AS order_value, payment_type 
FROM amazon_brazil.payments)
GROUP BY payment_type, order_value_segment
ORDER BY count DESC;
-------------------------------------------------------------------------------------

--2 Calculate the minimum, maximum, and average price for each category,
--- and list them in descending order by the average price.
SELECT product_category_name, 
 ROUND(MIN(price),1) AS min_price,
 MAX(price) AS max_price, 
 ROUND(AVG(price),1) AS avg_price
FROM 
(SELECT p.product_category_name, oi.price
FROM amazon_brazil.product p
JOIN amazon_brazil.order_items oi
ON p.product_id = oi.product_id )

GROUP BY product_category_name
ORDER BY avg_price DESC;
------------------------------------------------------------------------------------

--3 Find all customers with more than one order,and display their customer unique IDs 
--- along with the total number of orders they have placed.
SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS total_orders
FROM amazon_brazil.customers c
JOIN amazon_brazil.orders o
ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY total_orders DESC, c.customer_unique_id;
------------------------------------------------------------------------------------

--4 Amazon India wants to categorize customers ('New – order qty. = 1';'Returning'-order qty. 2 to 4;
--- 'Loyal' – order qty. >4) based on their purchase history. Use a temporary table to define these
--- categories and join it with the customers table to update and display the customer types.
DROP TABLE IF EXISTS temp_customer_types;
CREATE TEMP TABLE temp_customer_types AS
(SELECT c.customer_unique_id,
CASE
 WHEN COUNT(DISTINCT o.order_id) = 1 THEN 'New'
 WHEN COUNT(DISTINCT o.order_id) BETWEEN 2 AND 4 THEN 'Returning'
 WHEN COUNT(DISTINCT o.order_id) > 4 THEN 'Loyal'
 END AS customer_type
FROM amazon_brazil.customers c
JOIN amazon_brazil.orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id);
 
SELECT DISTINCT c.customer_unique_id, t.customer_type
FROM amazon_brazil.customers c
JOIN temp_customer_types t ON c.customer_unique_id = t.customer_unique_id
ORDER BY c.customer_unique_id;
-----------------------------------------------------------------------------------

--5 Use joins between the tables to calculate the total revenue for each product category.
--- Display the top 5 categories.
SELECT p.product_category_name, ROUND(SUM(oi.price), 1) AS total_revenue
FROM amazon_brazil.order_items oi
JOIN amazon_brazil.product p ON p.product_id = oi.product_id
GROUP BY p.product_category_name
ORDER BY total_revenue DESC LIMIT 5; 
-------------------------------------------------------------------------------------------------------------------------------------
---------------------------------------------

-- ANALYSIS 3

--1  Use a subquery to calculate total sales for each season (Spring, Summer, Autumn, Winter)
--- based on order purchase dates, and display the results. Spring is in the months of March, April and May. 
--- Summer is from June to August and Autumn is between September and November and rest months are Winter. 
SELECT CASE
  WHEN EXTRACT(MONTH FROM order_purchase_timestamp) IN (3,4,5) THEN 'Spring'
  WHEN EXTRACT(MONTH FROM order_purchase_timestamp) IN (6,7,8) THEN 'Summer'
  WHEN EXTRACT(MONTH FROM order_purchase_timestamp) IN (9,10,11) THEN 'Autumn'
  ELSE 'Winter'
  END AS season, SUM(p.payment_value) AS total_sales
FROM amazon_brazil.orders o
JOIN amazon_brazil.payments p
ON o.order_id = p.order_id
GROUP BY season
ORDER BY total_sales;
-------------------------------------------------------------------------------------

--2 Write a query that uses a subquery to filter products with a total quantity sold above the average quantity.
WITH product_quantities_sold AS
( SELECT product_id, COUNT(order_item_id) AS total_quantity_sold
FROM amazon_brazil.order_items
GROUP BY product_id )

SELECT product_id, total_quantity_sold
FROM product_quantities_sold
WHERE total_quantity_sold > (SELECT AVG(total_quantity_sold) FROM product_quantities_sold)
ORDER BY total_quantity_sold;
-------------------------------------------------------------------------------------

--3 Run a query to calculate total revenue generated each month and identify periods of peak and low sales.
--- Export the data to Excel and create a graph to visually represent revenue changes across the months. (YEAR 2018)
SELECT TO_CHAR(o.order_purchase_timestamp, 'MM') AS month, SUM(p.payment_value) as total_revenue
FROM amazon_brazil.orders o
JOIN amazon_brazil.payments p
ON o.order_id=p.order_id
WHERE EXTRACT(YEAR FROM order_purchase_timestamp) = 2018
GROUP BY TO_CHAR(o.order_purchase_timestamp, 'MM')
ORDER BY month;
-------------------------------------------------------------------------------------

--4 Create a segmentation based on purchase frequency: ‘Occasional’ for customers with 1-2 orders, 
--- ‘Regular’ for 3-5 orders, and ‘Loyal’ for more than 5 orders. Use a CTE to classify customers 
--- and their count and generate a chart in Excel to show the proportion of each segment.
WITH customer_orders_count AS
(SELECT DISTINCT customer_unique_id, count(DISTINCT(order_id)) AS total_orders_count
FROM amazon_brazil.orders o
JOIN amazon_brazil.customers c
ON o.customer_id = c.customer_id
GROUP BY customer_unique_id)

SELECT CASE
           WHEN total_orders_count IN (1,2) THEN 'Occasional'
           WHEN total_orders_count IN (3,4,5) THEN 'Regular'
           WHEN total_orders_count > (5) THEN 'Loyal' 
           END AS customer_type, 
COUNT(customer_unique_id) AS count
FROM customer_orders_count
GROUP BY customer_type;
------------------------------------------------------------------------------------

--5 You are required to rank customers based on their average order value (avg_order_value) to find the top 20 customers.
WITH customer_aov AS
(SELECT DISTINCT(o.customer_id), ROUND(AVG(p.payment_value),1) as avg_order_value
FROM amazon_brazil.orders o
JOIN amazon_brazil.payments p
ON o.order_id = p.order_id
GROUP BY customer_id)

SELECT customer_id, avg_order_value, customer_rank
FROM (SELECT customer_AOV.customer_id, customer_AOV.avg_order_value, 
DENSE_RANK() OVER (ORDER BY avg_order_value DESC) AS customer_rank
FROM customer_AOV)
WHERE customer_rank <= 20;
-------------------------------------------------------------------------------------

--6 Calculate monthly cumulative sales for each product from the date of its first sale. 
--- Use a recursive CTE to compute the cumulative sales (total_sales) for each product month by month.
WITH monthly_product_sales AS (
SELECT oi.product_id, DATE_TRUNC('month', o.order_purchase_timestamp) AS sale_month,
SUM(oi.price) AS monthly_sales
FROM amazon_brazil.orders o
JOIN amazon_brazil.order_items oi 
ON o.order_id = oi.order_id
GROUP BY oi.product_id, DATE_TRUNC('month', o.order_purchase_timestamp
))
SELECT 
    product_id,
    sale_month,
    SUM(monthly_sales) OVER (
        PARTITION BY product_id 
        ORDER BY sale_month 
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS total_sales
FROM monthly_product_sales;
-------------------------------------------------------------------------------------

--7 (For Year 2018), Write query to first calculate total monthly sales for each payment method,
--- then compute the percentage change from the previous month.
WITH monthly_payment_sales AS (
SELECT p.payment_type,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS sale_month,
        SUM(p.payment_value) AS monthly_total
FROM amazon_brazil.orders o
JOIN amazon_brazil.payments p
ON o.order_id = p.order_id
WHERE EXTRACT(YEAR FROM o.order_purchase_timestamp) = 2018
GROUP BY p.payment_type, DATE_TRUNC('month', o.order_purchase_timestamp)),
	
sales_with_lag AS (
SELECT payment_type, sale_month, monthly_total,
LAG(monthly_total) OVER (PARTITION BY payment_type ORDER BY sale_month) AS prev_month_total
FROM monthly_payment_sales)

SELECT payment_type, sale_month, monthly_total,
    ROUND(((monthly_total - prev_month_total)::NUMERIC / NULLIF(prev_month_total, 0)) * 100, 2) AS monthly_change
FROM sales_with_lag;





