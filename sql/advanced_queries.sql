-- Query 7
-- Calculate running total of revenue per region, ordered by date

-- Although this could be writtne as a single nestde query, i am using a samll CTE which makes it much easeir to read
-- As using the appraoach that first calcualte the daily reveneu and then calculate the running total/ 

WITH daily_revenue AS (
    SELECT
        o.region_code,
        o.order_date,
        SUM(
            oi.quantity * oi.unit_price * (1 - oi.discount_percent / 100.0)
        ) AS daily_revenue
    FROM orders o
    JOIN order_items oi
        ON o.order_id = oi.order_id
    GROUP BY
        o.region_code,
        o.order_date
)

SELECT
    region_code,
    order_date,
    ROUND(daily_revenue, 2) AS daily_revenue,
    ROUND(
        SUM(daily_revenue) OVER (
            PARTITION BY region_code
            ORDER BY order_date
        ), 2
    ) AS running_total
FROM daily_revenue
ORDER BY
    region_code,
    order_date;

-- Query 8
-- Ranking with DENSE_RANK :  For each category, rank products by total revenue

WITH product_revenue AS (
    SELECT p.category,
        p.product_name,
        
        SUM(
            oi.quantity * oi.unit_price * (1 - oi.discount_percent / 100.0)
    ) AS total_revenue

    FROM products p
    
    JOIN order_items oi ON p.product_id = oi.product_id
    
    GROUP BY p.category,
        p.product_name
)

SELECT category, product_name,
    
    ROUND(total_revenue, 2) AS total_revenue,
    
    DENSE_RANK() OVER (
        PARTITION BY category
        ORDER BY total_revenue DESC
    ) AS rank_in_category

FROM product_revenue

ORDER BY category, rank_in_category, product_name;

-- Query 9
-- Calculate days between consecutive orders using LAG()

WITH customer_orders AS (
    SELECT
        customer_id,
        order_date,
        LAG(order_date) OVER (
            PARTITION BY customer_id
            ORDER BY order_date
        ) AS previous_order_date
    FROM orders
),
order_gaps AS (
    SELECT
        customer_id,
        order_date,
        previous_order_date,
        EXTRACT(EPOCH FROM (order_date - previous_order_date)) / 86400 AS days_gap
    FROM customer_orders
    WHERE previous_order_date IS NOT NULL
),
average_gap AS (
    SELECT
        customer_id,
        ROUND(AVG(days_gap), 2) AS average_gap
    FROM order_gaps
    GROUP BY customer_id
)

SELECT
    customer_id,
    average_gap,
    CASE
        WHEN average_gap > 30 THEN 'At Risk'
        ELSE 'Active'
    END AS customer_status
FROM average_gap
ORDER BY average_gap DESC;

-- Query 10
-- Monthly customer revenue categorization using multiple CTEs

WITH monthly_revenue AS (
    SELECT
        o.customer_id,
        DATE_TRUNC('month', o.order_date) AS order_month,
        SUM(
            oi.quantity * oi.unit_price * (1 - oi.discount_percent / 100.0)
        ) AS monthly_revenue
    FROM orders o
    JOIN order_items oi
        ON o.order_id = oi.order_id
    GROUP BY
        o.customer_id,
        DATE_TRUNC('month', o.order_date)
),

customer_category AS (
    SELECT
        customer_id,
        order_month,
        monthly_revenue,
        CASE
            WHEN monthly_revenue > 10000 THEN 'High'
            WHEN monthly_revenue BETWEEN 5000 AND 10000 THEN 'Medium'
            ELSE 'Low'
        END AS revenue_category
    FROM monthly_revenue
)

SELECT
    order_month,
    revenue_category,
    COUNT(customer_id) AS total_customers
FROM customer_category
GROUP BY
    order_month,
    revenue_category
ORDER BY
    order_month,
    revenue_category;