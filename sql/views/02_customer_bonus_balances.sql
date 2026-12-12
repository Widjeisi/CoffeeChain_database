-- Бонусный баланс клиента. Использует v_order_totals.
CREATE OR REPLACE VIEW coffeechain.v_customer_bonus_balances AS
SELECT c.id AS customer_id, c.full_name,
       COALESCE(SUM(FLOOR(t.paid_amount * 0.05)) FILTER (WHERE t.status = 'выдан'), 0)
       - COALESCE(SUM(t.bonuses_spent), 0) AS bonus_balance
FROM coffeechain.customers c
LEFT JOIN coffeechain.v_order_totals t ON t.customer_id = c.id
GROUP BY c.id, c.full_name;
