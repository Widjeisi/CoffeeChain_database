--- Найти сотрудников, которые работали более 40 часов за последнюю неделю. Вывести имя, должность
--- и общее количество часов.

SELECT employees.full_name,
       employees.job_title,
       EXTRACT(EPOCH FROM SUM(shifts.ends_at - shifts.starts_at))
           / 3600 AS total_hours
FROM coffeechain.employees
JOIN coffeechain.shift_employees
    ON employees.id = shift_employees.employee_id
JOIN coffeechain.shifts
    ON shift_employees.shift_id = shifts.id
WHERE shifts.starts_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
    AND shifts.ends_at <= CURRENT_TIMESTAMP
GROUP BY employees.id, employees.full_name, employees.job_title
HAVING SUM(shifts.ends_at - shifts.starts_at) > INTERVAL '40 hours';
