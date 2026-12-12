-- Проверка запасов и списание ингредиентов при оформлении заказа.

CREATE OR REPLACE PROCEDURE coffeechain.place_order(
    IN p_shift_id INT,
    IN p_product_ids INT[],
    IN p_quantities INT[],
    IN p_channel TEXT,
    IN p_payment_method TEXT,
    IN p_customer_id INT,
    IN p_bonuses_spent INT,
    IN p_employee_id INT,
    OUT p_order_id INT
)
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
DECLARE
    v_cafe_id INT;
    v_missing JSONB;
    v_balance NUMERIC;
    v_paid_amount NUMERIC;
    v_updated_rows BIGINT;
BEGIN
    SELECT cafe_id INTO v_cafe_id
    FROM shifts
    WHERE id = p_shift_id
    FOR NO KEY UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Смена с ID % не найдена', p_shift_id;
    END IF;

    PERFORM 1 FROM cafes WHERE id = v_cafe_id FOR NO KEY UPDATE;
    LOCK TABLE menu, recipes IN SHARE MODE;
    CALL check_order_stock(v_cafe_id, p_product_ids, p_quantities, v_missing);

    IF v_missing <> '[]'::JSONB THEN
        RAISE EXCEPTION 'Для заказа недостаточно ингредиентов' USING DETAIL = v_missing::TEXT;
    END IF;

    IF p_customer_id IS NOT NULL THEN
        PERFORM 1 FROM customers WHERE id = p_customer_id FOR NO KEY UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Клиент с ID % не найден', p_customer_id;
        END IF;
        SELECT bonus_balance INTO v_balance
        FROM v_customer_bonus_balances
        WHERE customer_id = p_customer_id;

        IF p_bonuses_spent > v_balance THEN
            RAISE EXCEPTION 'На счёте доступно только % бонусов', v_balance;
        END IF;
    END IF;

    INSERT INTO orders (shift_id, employee_id, customer_id, channel, payment_method, bonuses_spent)
    VALUES (p_shift_id, p_employee_id, p_customer_id, p_channel, p_payment_method, p_bonuses_spent)
    RETURNING id INTO p_order_id;

    INSERT INTO order_items (order_id, menu_id, quantity, unit_price)
    SELECT p_order_id, m.id, SUM(basket.quantity), p.price
    FROM UNNEST(p_product_ids, p_quantities) AS basket (product_id, quantity)
    JOIN menu m ON m.cafe_id = v_cafe_id AND m.product_id = basket.product_id
    JOIN products p ON p.id = m.product_id
    GROUP BY m.id, p.price;

    SELECT paid_amount INTO v_paid_amount
    FROM v_order_totals
    WHERE order_id = p_order_id;

    IF v_paid_amount < 0 THEN
        RAISE EXCEPTION 'Сумма списания бонусов превышает стоимость заказа';
    END IF;

    INSERT INTO order_ingredients (order_id, ingredient_id, quantity)
    SELECT i.order_id, r.ingredient_id, SUM(i.quantity * r.quantity)
    FROM order_items i
    JOIN menu m ON m.id = i.menu_id
    JOIN recipes r ON r.product_id = m.product_id
    WHERE i.order_id = p_order_id
    GROUP BY i.order_id, r.ingredient_id;

    UPDATE inventory s
    SET quantity = s.quantity - u.quantity
    FROM order_ingredients u
    WHERE u.order_id = p_order_id
      AND s.cafe_id = v_cafe_id AND s.ingredient_id = u.ingredient_id
      AND s.quantity >= u.quantity;

    GET DIAGNOSTICS v_updated_rows = ROW_COUNT;
    IF v_updated_rows <> (
        SELECT COUNT(*)
        FROM order_ingredients
        WHERE order_id = p_order_id
    ) THEN
        RAISE EXCEPTION 'Остатки изменились. Проверьте корзину ещё раз';
    END IF;
END;
$$;

-- Вызов оформления заказа по прежней сигнатуре.
CREATE OR REPLACE PROCEDURE coffeechain.place_order(
    IN p_shift_id INT,
    IN p_product_ids INT[],
    IN p_quantities INT[],
    IN p_channel TEXT,
    IN p_payment_method TEXT,
    IN p_customer_id INT,
    IN p_bonuses_spent INT,
    OUT p_order_id INT
)
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
BEGIN
    CALL place_order(
        p_shift_id, p_product_ids, p_quantities, p_channel, p_payment_method,
        p_customer_id, p_bonuses_spent, NULL::INT, p_order_id
    );
END;
$$;
