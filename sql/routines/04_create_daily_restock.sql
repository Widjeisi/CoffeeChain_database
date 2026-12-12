-- Заявки на поставку по остаткам ниже минимального порога.
-- Расчёт учитывает недельную потребность и уже открытые заявки.

CREATE OR REPLACE PROCEDURE coffeechain.create_daily_restock()
LANGUAGE plpgsql
AS $$
BEGIN

    INSERT INTO coffeechain.restock_runs (run_date)
    VALUES (CURRENT_DATE)
    ON CONFLICT (run_date) DO NOTHING;

    IF NOT FOUND THEN
        RETURN;
    END IF;

    WITH consumption AS (
        SELECT shifts.cafe_id,
               order_ingredients.ingredient_id,
               SUM(order_ingredients.quantity) / 4 AS weekly_need
        FROM coffeechain.order_ingredients
        JOIN coffeechain.orders
            ON order_ingredients.order_id = orders.id
        JOIN coffeechain.shifts
            ON orders.shift_id = shifts.id
        JOIN coffeechain.cafes
            ON shifts.cafe_id = cafes.id
        WHERE (orders.created_at AT TIME ZONE cafes.time_zone)::date
            BETWEEN
                (CURRENT_TIMESTAMP AT TIME ZONE cafes.time_zone)::date - 28
                AND
                (CURRENT_TIMESTAMP AT TIME ZONE cafes.time_zone)::date - 1
        GROUP BY shifts.cafe_id, order_ingredients.ingredient_id
    ),

    pending AS (
        SELECT cafe_id,
               ingredient_id,
               SUM(quantity) AS pending_quantity
        FROM coffeechain.supply_requests
        WHERE received_on IS NULL
        GROUP BY cafe_id, ingredient_id
    ),

    restock AS (
        SELECT inventory.cafe_id,
               inventory.ingredient_id,
               ingredients.unit,
               GREATEST(
                   inventory.min_quantity,
                   COALESCE(consumption.weekly_need, 0)
               ) - inventory.quantity
                 - COALESCE(pending.pending_quantity, 0) AS needed
        FROM coffeechain.inventory
        JOIN coffeechain.ingredients
            ON inventory.ingredient_id = ingredients.id
        LEFT JOIN consumption
            ON inventory.cafe_id = consumption.cafe_id
            AND inventory.ingredient_id = consumption.ingredient_id
        LEFT JOIN pending
            ON inventory.cafe_id = pending.cafe_id
            AND inventory.ingredient_id = pending.ingredient_id
        WHERE inventory.quantity < inventory.min_quantity
    )

    INSERT INTO coffeechain.supply_requests
        (cafe_id, ingredient_id, requested_on, quantity)
    SELECT cafe_id,
           ingredient_id,
           CURRENT_DATE,
           CASE
               WHEN unit = 'шт' THEN CEIL(needed)
               ELSE CEIL(needed * 1000) / 1000
           END
    FROM restock
    WHERE needed > 0;

END;
$$;
