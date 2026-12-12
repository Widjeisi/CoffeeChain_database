--- Эффективность сотрудников. Найти наиболее эффективных бариста (по соотношению количества
--- обслуженных заказов к рабочим часам) для каждой кофейни

CREATE OR REPLACE VIEW coffeechain.v_best_baristas AS

WITH work_hours AS (
    SELECT shifts.cafe_id,
           shift_employees.employee_id,
           EXTRACT(EPOCH FROM SUM(shifts.ends_at - shifts.starts_at))
               / 3600 AS total_hours
    FROM coffeechain.shifts
    JOIN coffeechain.shift_employees
        ON shifts.id = shift_employees.shift_id
    WHERE shifts.ends_at <= CURRENT_TIMESTAMP
    GROUP BY shifts.cafe_id, shift_employees.employee_id
),

served_orders AS (
    SELECT shifts.cafe_id,
           orders.employee_id,
           COUNT(*) AS total_orders
    FROM coffeechain.orders
    JOIN coffeechain.shifts
        ON orders.shift_id = shifts.id
    WHERE orders.status = 'выдан'
        AND shifts.ends_at <= CURRENT_TIMESTAMP
    GROUP BY shifts.cafe_id, orders.employee_id
)

SELECT DISTINCT ON (work_hours.cafe_id)
       cafes.name AS cafe_name,
       employees.full_name,
       work_hours.total_hours,
       COALESCE(served_orders.total_orders, 0) AS total_orders,
       COALESCE(served_orders.total_orders, 0)
           / work_hours.total_hours AS efficiency
FROM work_hours
JOIN coffeechain.employees
    ON work_hours.employee_id = employees.id
JOIN coffeechain.cafes
    ON work_hours.cafe_id = cafes.id
LEFT JOIN served_orders
    ON work_hours.employee_id = served_orders.employee_id
    AND work_hours.cafe_id = served_orders.cafe_id
WHERE employees.job_title = 'бариста'
    AND work_hours.total_hours > 0
ORDER BY work_hours.cafe_id, efficiency DESC, employees.id;
