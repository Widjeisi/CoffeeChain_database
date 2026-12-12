-- Топ-5 продуктов в каждой кофейне за последний месяц.
-- Считаем продажи и присваиваем продуктам места внутри каждой кофейни.

CREATE OR REPLACE VIEW coffeechain.v_top_products AS
WITH sales AS (
    SELECT s.cafe_id, m.product_id, SUM(i.quantity) AS units_sold
    FROM coffeechain.orders o
    JOIN coffeechain.shifts s ON s.id = o.shift_id
    JOIN coffeechain.cafes c ON c.id = s.cafe_id
    JOIN coffeechain.order_items i ON i.order_id = o.id
    JOIN coffeechain.menu m ON m.id = i.menu_id
    WHERE o.status = 'выдан'
      AND o.created_at >= (
          (CURRENT_TIMESTAMP AT TIME ZONE c.time_zone) - INTERVAL '1 month'
      ) AT TIME ZONE c.time_zone
      AND o.created_at <= CURRENT_TIMESTAMP
    GROUP BY s.cafe_id, m.product_id
),
ranked AS (
    SELECT cafe_id, product_id, units_sold,
           ROW_NUMBER() OVER (
               PARTITION BY cafe_id
               ORDER BY units_sold DESC, product_id
           ) AS place
    FROM sales
)
SELECT r.cafe_id, c.name AS cafe, p.name AS product, r.units_sold, r.place
FROM ranked r
JOIN coffeechain.cafes c ON c.id = r.cafe_id
JOIN coffeechain.products p ON p.id = r.product_id
WHERE r.place <= 5;
