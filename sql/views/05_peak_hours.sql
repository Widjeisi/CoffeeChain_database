-- Час с максимальной выручкой за последний месяц по каждой кофейне.
-- Будни и выходные считаются отдельно по местному времени кофейни.

CREATE OR REPLACE VIEW coffeechain.v_peak_hours AS

WITH order_totals AS (
    SELECT order_id,
           SUM(quantity * unit_price) AS total
    FROM coffeechain.order_items
    GROUP BY order_id
)

SELECT DISTINCT ON (cafes.id, day_type)
       cafes.name AS cafe_name,
       CASE
           WHEN EXTRACT(ISODOW FROM orders.created_at
               AT TIME ZONE cafes.time_zone) IN (6, 7)
           THEN 'выходные'
           ELSE 'будни'
       END AS day_type,
       EXTRACT(HOUR FROM orders.created_at
           AT TIME ZONE cafes.time_zone) AS hour_of_day,
       SUM(order_totals.total - orders.bonuses_spent) AS total_revenue
FROM coffeechain.orders
JOIN order_totals
    ON orders.id = order_totals.order_id
JOIN coffeechain.shifts
    ON orders.shift_id = shifts.id
JOIN coffeechain.cafes
    ON shifts.cafe_id = cafes.id
WHERE orders.created_at BETWEEN
    CURRENT_TIMESTAMP - INTERVAL '1 month' AND CURRENT_TIMESTAMP
    AND orders.status = 'выдан'
GROUP BY cafes.id, day_type, hour_of_day
ORDER BY cafes.id, day_type, total_revenue DESC, hour_of_day;
