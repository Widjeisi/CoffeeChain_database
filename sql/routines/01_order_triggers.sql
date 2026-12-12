-- Триггеры нумерации, назначения сотрудника и проверки связей заказа.
BEGIN;
SET LOCAL search_path TO coffeechain, pg_catalog;

-- Позиция заказа должна быть из меню кофейни, в которой проходит его смена.
CREATE FUNCTION check_order_item_cafe()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
BEGIN
    PERFORM 1
    FROM orders o
    JOIN shifts s ON s.id = o.shift_id
    JOIN menu m ON m.cafe_id = s.cafe_id
    WHERE o.id = NEW.order_id AND m.id = NEW.menu_id
    FOR SHARE OF o, s, m;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Позиция заказа должна быть из меню кофейни его смены';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_item_matches_shift_cafe
BEFORE INSERT OR UPDATE OF order_id, menu_id ON order_items
FOR EACH ROW EXECUTE FUNCTION check_order_item_cafe();

-- Проверка изменений, которые могли бы перенести уже учтённую продажу на другой склад.
CREATE FUNCTION protect_order_history()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
BEGIN
    CASE TG_TABLE_NAME
        WHEN 'orders' THEN
            PERFORM 1
            FROM shifts old_shift
            JOIN shifts new_shift ON new_shift.cafe_id = old_shift.cafe_id
            WHERE old_shift.id = OLD.shift_id AND new_shift.id = NEW.shift_id
            FOR SHARE OF old_shift, new_shift;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'Заказ можно переназначить только на смену той же кофейни';
            END IF;
        WHEN 'shifts' THEN
            IF EXISTS (SELECT 1 FROM orders WHERE shift_id = OLD.id) THEN
                RAISE EXCEPTION 'У смены с заказами нельзя сменить кофейню';
            END IF;
        WHEN 'menu' THEN
            IF EXISTS (SELECT 1 FROM order_items WHERE menu_id = OLD.id) THEN
                RAISE EXCEPTION 'Позиция меню уже используется в заказах';
            END IF;
    END CASE;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_stays_in_shift_cafe
BEFORE UPDATE OF shift_id ON orders
FOR EACH ROW
WHEN (OLD.shift_id IS DISTINCT FROM NEW.shift_id)
EXECUTE FUNCTION protect_order_history();

CREATE TRIGGER shift_cafe_preserves_orders
BEFORE UPDATE OF cafe_id ON shifts
FOR EACH ROW
WHEN (OLD.cafe_id IS DISTINCT FROM NEW.cafe_id)
EXECUTE FUNCTION protect_order_history();

CREATE TRIGGER menu_preserves_order_items
BEFORE UPDATE OF cafe_id, product_id ON menu
FOR EACH ROW
WHEN (OLD.cafe_id IS DISTINCT FROM NEW.cafe_id OR OLD.product_id IS DISTINCT FROM NEW.product_id)
EXECUTE FUNCTION protect_order_history();

-- Счётчик хранится в строке смены. UPDATE назначает номер и блокирует строку до завершения транзакции.
CREATE FUNCTION assign_order_number()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.shift_id IS NOT DISTINCT FROM OLD.shift_id THEN
            IF NEW.order_no IS DISTINCT FROM OLD.order_no THEN
                RAISE EXCEPTION 'Номер заказа присваивается автоматически';
            END IF;
            RETURN NEW;
        END IF;
    ELSIF NEW.order_no IS NOT NULL THEN
        RAISE EXCEPTION 'Номер заказа присваивается автоматически';
    END IF;

    IF NEW.shift_id IS NULL THEN
        RAISE EXCEPTION 'Для заказа нужно указать смену'
            USING ERRCODE = 'not_null_violation', COLUMN = 'shift_id';
    END IF;

    UPDATE shifts
    SET last_order_no = last_order_no + 1
    WHERE id = NEW.shift_id
    RETURNING last_order_no INTO NEW.order_no;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Смена с ID % не найдена', NEW.shift_id
            USING ERRCODE = 'foreign_key_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_update_number_in_shift
BEFORE INSERT OR UPDATE OF shift_id, order_no ON orders
FOR EACH ROW EXECUTE FUNCTION assign_order_number();

-- Старые вызовы подходят для смен с одним сотрудником.
-- Явно выбранного сотрудника проверяет составной внешний ключ.
CREATE FUNCTION assign_order_employee()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO coffeechain, public
AS $$
DECLARE
    v_assigned_count BIGINT;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.shift_id IS NOT DISTINCT FROM OLD.shift_id
            OR NEW.employee_id IS DISTINCT FROM OLD.employee_id THEN
            RETURN NEW;
        END IF;

        -- При переносе заказа сохраняем сотрудника, если он есть и в новой смене.
        IF EXISTS (
            SELECT 1
            FROM shift_employees
            WHERE shift_id = NEW.shift_id AND employee_id = NEW.employee_id
        ) THEN
            RETURN NEW;
        END IF;

        NEW.employee_id := NULL;
    END IF;

    IF NEW.employee_id IS NOT NULL THEN
        RETURN NEW;
    END IF;

    SELECT COUNT(*), MIN(employee_id)
    INTO v_assigned_count, NEW.employee_id
    FROM shift_employees
    WHERE shift_id = NEW.shift_id;

    IF v_assigned_count = 0 THEN
        RAISE EXCEPTION 'В смену с ID % не назначены сотрудники', NEW.shift_id
            USING ERRCODE = 'not_null_violation', COLUMN = 'employee_id';
    ELSIF v_assigned_count > 1 THEN
        RAISE EXCEPTION 'В смене с ID % несколько сотрудников. Укажите сотрудника заказа', NEW.shift_id
            USING ERRCODE = 'not_null_violation', COLUMN = 'employee_id';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_assign_employee
BEFORE INSERT OR UPDATE OF shift_id ON orders
FOR EACH ROW EXECUTE FUNCTION assign_order_employee();

COMMIT;
