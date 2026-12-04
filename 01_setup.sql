-- Run in a NEW database named delivery_performance. No existing tables are dropped.
CREATE SCHEMA IF NOT EXISTS delivery;
CREATE TABLE delivery.items (
    order_id bigint,
    order_item_id bigint,
    actual_days integer,
    scheduled_days integer,
    delivery_status text,
    order_status text,
    shipping_mode text,
    order_region text
);
-- Import delivery_items.csv into this table using pgAdmin Import/Export Data.
-- Format CSV, Header Yes, delimiter comma, encoding UTF8; all columns in table order.
