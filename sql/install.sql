\set ON_ERROR_STOP on

\ir 01_schema.sql
\ir 02_seed_data.sql
\ir views/01_order_totals.sql
\ir views/02_customer_bonus_balances.sql
\ir views/03_top_products.sql
\ir views/04_best_baristas.sql
\ir views/05_peak_hours.sql
\ir routines/01_order_triggers.sql
\ir routines/02_check_order_stock.sql
\ir routines/03_place_order.sql
\ir routines/04_create_daily_restock.sql
