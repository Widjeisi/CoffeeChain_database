-- Средний фактически оплаченный чек по выданным заказам.
-- HAVING оставляет кофейни со средним чеком строго выше 500 рублей.

SELECT c.name AS cafe, c.city, ROUND(AVG(t.paid_amount), 2) AS avg_check
FROM coffeechain.cafes c
JOIN coffeechain.v_order_totals t ON t.cafe_id = c.id
WHERE t.status = 'выдан'
GROUP BY c.id, c.name, c.city
HAVING AVG(t.paid_amount) > 500;
