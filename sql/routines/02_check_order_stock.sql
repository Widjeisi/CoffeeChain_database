-- Проверка запасов для корзины.
-- Суммируем расход по рецептам и сравниваем его с остатками.

CREATE OR REPLACE PROCEDURE coffeechain.check_order_stock(
    IN p_cafe_id INT,
    IN p_product_ids INT[],
    IN p_quantities INT[],
    OUT p_missing JSONB
)
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cafes WHERE id = p_cafe_id) THEN
        RAISE EXCEPTION 'Кофейня с ID % не найдена', p_cafe_id;
    END IF;

    IF p_product_ids IS NULL OR p_quantities IS NULL
       OR CARDINALITY(p_product_ids) = 0
       OR CARDINALITY(p_product_ids) <> CARDINALITY(p_quantities)
       OR ARRAY_NDIMS(p_product_ids) <> 1 OR ARRAY_NDIMS(p_quantities) <> 1 THEN
        RAISE EXCEPTION 'Передайте два непустых одномерных массива одинаковой длины';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM UNNEST(p_product_ids, p_quantities) AS basket (product_id, quantity)
        LEFT JOIN menu m ON m.cafe_id = p_cafe_id AND m.product_id = basket.product_id
        WHERE m.product_id IS NULL OR basket.quantity IS NULL OR basket.quantity <= 0
           OR NOT EXISTS (SELECT 1 FROM recipes r WHERE r.product_id = basket.product_id)
    ) THEN
        RAISE EXCEPTION 'Для каждой позиции нужен продукт из меню с рецептом и положительным количеством';
    END IF;

    WITH required AS (
        SELECT r.ingredient_id, SUM(basket.quantity * r.quantity) AS quantity
        FROM UNNEST(p_product_ids, p_quantities) AS basket (product_id, quantity)
        JOIN recipes r ON r.product_id = basket.product_id
        GROUP BY r.ingredient_id
    )
    SELECT COALESCE(
        JSONB_AGG(
            JSONB_BUILD_OBJECT(
                'ingredient', i.name,
                'unit', i.unit,
                'required', r.quantity,
                'available', COALESCE(s.quantity, 0),
                'shortage', r.quantity - COALESCE(s.quantity, 0)
            )
            ORDER BY i.name, i.id
        ),
        '[]'::JSONB
    )
    INTO p_missing
    FROM required r
    JOIN ingredients i ON i.id = r.ingredient_id
    LEFT JOIN inventory s ON s.cafe_id = p_cafe_id AND s.ingredient_id = r.ingredient_id
    WHERE r.quantity > COALESCE(s.quantity, 0);
END;
$$;
