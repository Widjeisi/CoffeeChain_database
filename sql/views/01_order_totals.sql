-- Стоимость заказа и сумма к оплате после списания бонусов.
CREATE OR REPLACE VIEW coffeechain.v_order_totals AS
WITH item_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS total_amount
    FROM coffeechain.order_items
    GROUP BY order_id
)
SELECT s.cafe_id, o.order_no, o.customer_id, o.created_at, o.status, o.bonuses_spent,
       t.total_amount, t.total_amount - o.bonuses_spent AS paid_amount, o.id AS order_id
FROM coffeechain.orders o
JOIN coffeechain.shifts s ON s.id = o.shift_id
JOIN item_totals t ON t.order_id = o.id;
