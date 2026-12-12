-- Таблицы, связи и ограничения CoffeeChain.
BEGIN;

CREATE SCHEMA coffeechain;
SET LOCAL search_path TO coffeechain, pg_catalog;

CREATE TABLE IF NOT EXISTS coffeechain.cafes
(
    id integer NOT NULL,
    name character varying(100) COLLATE pg_catalog."default" NOT NULL,
    city character varying(100) COLLATE pg_catalog."default" NOT NULL,
    address character varying(200) COLLATE pg_catalog."default" NOT NULL,
    opens_at time without time zone NOT NULL,
    closes_at time without time zone NOT NULL,
    time_zone text COLLATE pg_catalog."default" NOT NULL,
    CONSTRAINT cafes_pkey PRIMARY KEY (id),
    CONSTRAINT cafes_city_address_key UNIQUE (city, address)
);

CREATE TABLE IF NOT EXISTS coffeechain.categories
(
    id integer NOT NULL,
    name character varying(60) COLLATE pg_catalog."default" NOT NULL,
    CONSTRAINT categories_pkey PRIMARY KEY (id),
    CONSTRAINT categories_name_key UNIQUE (name)
);

CREATE TABLE IF NOT EXISTS coffeechain.customers
(
    id integer NOT NULL,
    full_name character varying(120) COLLATE pg_catalog."default" NOT NULL,
    phone character varying(20) COLLATE pg_catalog."default" NOT NULL,
    CONSTRAINT customers_pkey PRIMARY KEY (id),
    CONSTRAINT customers_phone_key UNIQUE (phone)
);

CREATE TABLE IF NOT EXISTS coffeechain.employees
(
    id integer NOT NULL,
    full_name character varying(120) COLLATE pg_catalog."default" NOT NULL,
    job_title character varying(20) COLLATE pg_catalog."default" NOT NULL,
    hourly_rate numeric(10, 2) NOT NULL,
    max_weekly_hours integer NOT NULL,
    CONSTRAINT employees_pkey PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS coffeechain.ingredients
(
    id integer NOT NULL,
    name character varying(100) COLLATE pg_catalog."default" NOT NULL,
    unit character varying(2) COLLATE pg_catalog."default" NOT NULL,
    CONSTRAINT ingredients_pkey PRIMARY KEY (id),
    CONSTRAINT ingredients_name_key UNIQUE (name)
);

CREATE TABLE IF NOT EXISTS coffeechain.inventory
(
    cafe_id integer NOT NULL,
    ingredient_id integer NOT NULL,
    quantity numeric(14, 3) NOT NULL,
    min_quantity numeric(14, 3) NOT NULL,
    CONSTRAINT inventory_pkey PRIMARY KEY (cafe_id, ingredient_id)
);

CREATE TABLE IF NOT EXISTS coffeechain.menu
(
    id integer NOT NULL GENERATED ALWAYS AS IDENTITY ( INCREMENT 1 START 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1 ),
    cafe_id integer NOT NULL,
    product_id integer NOT NULL,
    CONSTRAINT menu_pkey PRIMARY KEY (cafe_id, product_id),
    CONSTRAINT menu_id_key UNIQUE (id)
);

CREATE TABLE IF NOT EXISTS coffeechain.order_ingredients
(
    order_id integer NOT NULL,
    ingredient_id integer NOT NULL,
    quantity numeric(14, 3) NOT NULL,
    CONSTRAINT order_ingredients_pkey PRIMARY KEY (order_id, ingredient_id)
);

CREATE TABLE IF NOT EXISTS coffeechain.order_items
(
    order_id integer NOT NULL,
    menu_id integer NOT NULL,
    quantity integer NOT NULL,
    unit_price numeric(10, 2) NOT NULL,
    CONSTRAINT order_items_pkey PRIMARY KEY (order_id, menu_id)
);

CREATE TABLE IF NOT EXISTS coffeechain.orders
(
    id integer NOT NULL GENERATED ALWAYS AS IDENTITY ( INCREMENT 1 START 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1 ),
    order_no integer NOT NULL,
    shift_id integer NOT NULL,
    customer_id integer,
    created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    channel character varying(20) COLLATE pg_catalog."default" NOT NULL,
    payment_method character varying(20) COLLATE pg_catalog."default" NOT NULL,
    status character varying(20) COLLATE pg_catalog."default" NOT NULL DEFAULT 'готовится'::character varying,
    bonuses_spent integer NOT NULL DEFAULT 0,
    employee_id integer NOT NULL,
    CONSTRAINT orders_pkey PRIMARY KEY (id),
    CONSTRAINT orders_shift_id_order_no_key UNIQUE (shift_id, order_no)
);

CREATE TABLE IF NOT EXISTS coffeechain.products
(
    id integer NOT NULL,
    category_id integer NOT NULL,
    name character varying(100) COLLATE pg_catalog."default" NOT NULL,
    price numeric(10, 2) NOT NULL,
    calories integer NOT NULL,
    CONSTRAINT products_pkey PRIMARY KEY (id),
    CONSTRAINT products_category_id_name_key UNIQUE (category_id, name)
);

CREATE TABLE IF NOT EXISTS coffeechain.recipes
(
    product_id integer NOT NULL,
    ingredient_id integer NOT NULL,
    quantity numeric(14, 3) NOT NULL,
    CONSTRAINT recipes_pkey PRIMARY KEY (product_id, ingredient_id)
);

CREATE TABLE IF NOT EXISTS coffeechain.restock_runs
(
    run_date date NOT NULL,
    started_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT restock_runs_pkey PRIMARY KEY (run_date)
);

CREATE TABLE IF NOT EXISTS coffeechain.shift_employees
(
    shift_id integer NOT NULL,
    employee_id integer NOT NULL,
    CONSTRAINT shift_employees_pkey PRIMARY KEY (shift_id, employee_id)
);

CREATE TABLE IF NOT EXISTS coffeechain.shifts
(
    id integer NOT NULL GENERATED ALWAYS AS IDENTITY ( INCREMENT 1 START 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1 ),
    cafe_id integer NOT NULL,
    shift_no integer NOT NULL,
    starts_at timestamp with time zone NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    last_order_no integer NOT NULL DEFAULT 0,
    CONSTRAINT shifts_pkey PRIMARY KEY (id),
    CONSTRAINT shifts_cafe_id_shift_no_key UNIQUE (cafe_id, shift_no)
);

CREATE TABLE IF NOT EXISTS coffeechain.supply_requests
(
    cafe_id integer NOT NULL,
    ingredient_id integer NOT NULL,
    requested_on date NOT NULL,
    quantity numeric(14, 3) NOT NULL,
    received_on date,
    CONSTRAINT supply_requests_pkey PRIMARY KEY (cafe_id, ingredient_id, requested_on)
);

ALTER TABLE IF EXISTS coffeechain.inventory
    ADD CONSTRAINT inventory_cafe_id_fkey FOREIGN KEY (cafe_id)
    REFERENCES coffeechain.cafes (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.inventory
    ADD CONSTRAINT inventory_ingredient_id_fkey FOREIGN KEY (ingredient_id)
    REFERENCES coffeechain.ingredients (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.menu
    ADD CONSTRAINT menu_cafe_id_fkey FOREIGN KEY (cafe_id)
    REFERENCES coffeechain.cafes (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.menu
    ADD CONSTRAINT menu_product_id_fkey FOREIGN KEY (product_id)
    REFERENCES coffeechain.products (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.order_ingredients
    ADD CONSTRAINT order_ingredients_ingredient_id_fkey FOREIGN KEY (ingredient_id)
    REFERENCES coffeechain.ingredients (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.order_ingredients
    ADD CONSTRAINT order_ingredients_order_id_fkey FOREIGN KEY (order_id)
    REFERENCES coffeechain.orders (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.order_items
    ADD CONSTRAINT order_items_menu_id_fkey FOREIGN KEY (menu_id)
    REFERENCES coffeechain.menu (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;
CREATE INDEX IF NOT EXISTS ix_order_items_menu_id
    ON coffeechain.order_items(menu_id);


ALTER TABLE IF EXISTS coffeechain.order_items
    ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id)
    REFERENCES coffeechain.orders (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.orders
    ADD CONSTRAINT orders_customer_id_fkey FOREIGN KEY (customer_id)
    REFERENCES coffeechain.customers (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;
CREATE INDEX IF NOT EXISTS ix_orders_customer_id
    ON coffeechain.orders(customer_id);


ALTER TABLE IF EXISTS coffeechain.orders
    ADD CONSTRAINT orders_shift_employee_fkey FOREIGN KEY (shift_id, employee_id)
    REFERENCES coffeechain.shift_employees (shift_id, employee_id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.products
    ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id)
    REFERENCES coffeechain.categories (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.recipes
    ADD CONSTRAINT recipes_ingredient_id_fkey FOREIGN KEY (ingredient_id)
    REFERENCES coffeechain.ingredients (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.recipes
    ADD CONSTRAINT recipes_product_id_fkey FOREIGN KEY (product_id)
    REFERENCES coffeechain.products (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.shift_employees
    ADD CONSTRAINT shift_employees_employee_id_fkey FOREIGN KEY (employee_id)
    REFERENCES coffeechain.employees (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.shift_employees
    ADD CONSTRAINT shift_employees_shift_id_fkey FOREIGN KEY (shift_id)
    REFERENCES coffeechain.shifts (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE CASCADE;


ALTER TABLE IF EXISTS coffeechain.shifts
    ADD CONSTRAINT shifts_cafe_id_fkey FOREIGN KEY (cafe_id)
    REFERENCES coffeechain.cafes (id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.supply_requests
    ADD CONSTRAINT supply_requests_cafe_id_ingredient_id_fkey FOREIGN KEY (cafe_id, ingredient_id)
    REFERENCES coffeechain.inventory (cafe_id, ingredient_id) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;


ALTER TABLE IF EXISTS coffeechain.supply_requests
    ADD CONSTRAINT supply_requests_requested_on_fkey FOREIGN KEY (requested_on)
    REFERENCES coffeechain.restock_runs (run_date) MATCH SIMPLE
    ON UPDATE NO ACTION
    ON DELETE NO ACTION;

-- Проверки значений из исходного проекта, отсутствующие в экспорте ERD.
ALTER TABLE cafes ADD CHECK (opens_at <> closes_at);
ALTER TABLE employees
    ADD CHECK (hourly_rate > 0),
    ADD CHECK (job_title IN ('бариста', 'менеджер', 'повар')),
    ADD CHECK (max_weekly_hours BETWEEN 1 AND 168);
ALTER TABLE ingredients ADD CHECK (unit IN ('л', 'кг', 'шт'));
ALTER TABLE inventory ADD CHECK (quantity >= 0), ADD CHECK (min_quantity >= 0);
ALTER TABLE order_ingredients ADD CHECK (quantity > 0);
ALTER TABLE order_items ADD CHECK (quantity > 0), ADD CHECK (unit_price > 0);
ALTER TABLE orders
    ADD CHECK (order_no > 0),
    ADD CHECK (channel IN ('касса', 'приложение')),
    ADD CHECK (payment_method IN ('наличные', 'карта', 'онлайн')),
    ADD CHECK (status IN ('готовится', 'готов', 'выдан')),
    ADD CHECK (bonuses_spent >= 0),
    ADD CHECK (bonuses_spent = 0 OR customer_id IS NOT NULL);
ALTER TABLE products ADD CHECK (calories >= 0), ADD CHECK (price > 0);
ALTER TABLE recipes ADD CHECK (quantity > 0);
ALTER TABLE shifts
    ADD CHECK (ends_at > starts_at),
    ADD CHECK (shift_no > 0),
    ADD CHECK (last_order_no >= 0);
ALTER TABLE supply_requests
    ADD CHECK (received_on >= requested_on),
    ADD CHECK (quantity > 0);

CREATE INDEX IF NOT EXISTS ix_orders_status_created_at ON orders (status, created_at);
CREATE INDEX IF NOT EXISTS ix_orders_shift_created_at ON orders (shift_id, created_at);
CREATE INDEX IF NOT EXISTS ix_shifts_ends_at ON shifts (ends_at);

COMMIT;
