CREATE SCHEMA IF NOT EXISTS delivery;

CREATE TABLE IF NOT EXISTS delivery.items (
    order_id bigint,
    order_item_id bigint,
    actual_days integer,
    scheduled_days integer,
    delivery_status text,
    order_status text,
    shipping_mode text,
    order_region text
);
SELECT
    COUNT(*) AS imported_rows,
    COUNT(DISTINCT order_id) AS unique_orders
FROM delivery.items;
SELECT
    order_item_id,
    COUNT(*) AS occurrences
FROM delivery.items
GROUP BY order_item_id
HAVING COUNT(*) > 1
   OR order_item_id IS NULL;
SELECT
    COUNT(*) FILTER (
        WHERE order_id IS NULL
    ) AS missing_order_ids,
    COUNT(*) FILTER (
        WHERE actual_days IS NULL
           OR scheduled_days IS NULL
    ) AS missing_shipping_days,
    COUNT(*) FILTER (
        WHERE actual_days < 0
           OR scheduled_days < 0
    ) AS negative_shipping_days
FROM delivery.items;
SELECT
    order_id,
    COUNT(*) AS product_lines
FROM delivery.items
GROUP BY order_id
HAVING COUNT(DISTINCT (
    actual_days,
    scheduled_days,
    delivery_status,
    order_status,
    shipping_mode,
    order_region
)) > 1;
CREATE OR REPLACE VIEW delivery.eligible_orders AS
SELECT DISTINCT
    order_id,
    actual_days,
    scheduled_days,
    delivery_status,
    order_status,
    shipping_mode,
    order_region,
    actual_days - scheduled_days AS delay_days,
    CASE
        WHEN actual_days <= scheduled_days THEN 1
        ELSE 0
    END AS on_time_flag
FROM delivery.items
WHERE order_id IS NOT NULL
  AND actual_days >= 0
  AND scheduled_days >= 0
  AND LOWER(TRIM(delivery_status)) IN (
      'advance shipping',
      'shipping on time',
      'late delivery'
  )
  AND UPPER(TRIM(order_status)) NOT IN (
      'CANCELED',
      'SUSPECTED_FRAUD'
  );
SELECT
    COUNT(*) AS eligible_orders,
    SUM(on_time_flag) AS on_time_orders,
    COUNT(*) FILTER (
        WHERE delay_days > 0
    ) AS late_orders,
    ROUND(
        100.0 * AVG(on_time_flag), 2
    ) AS on_time_percentage,
    ROUND(
        AVG(delay_days) FILTER (WHERE delay_days > 0), 2
    ) AS average_days_late
FROM delivery.eligible_orders;
SELECT
    shipping_mode,
    COUNT(*) AS total_orders,
    COUNT(*) FILTER (
        WHERE delay_days > 0
    ) AS late_orders,
    ROUND(
        100.0 * AVG(on_time_flag), 2
    ) AS on_time_percentage,
    ROUND(
        AVG(actual_days), 2
    ) AS average_actual_days,
    ROUND(
        AVG(scheduled_days), 2
    ) AS average_scheduled_days,
    ROUND(
        AVG(delay_days) FILTER (WHERE delay_days > 0), 2
    ) AS average_days_late
FROM delivery.eligible_orders
GROUP BY shipping_mode
ORDER BY on_time_percentage;
SELECT
    shipping_mode,
    scheduled_days,
    actual_days,
    delay_days,
    COUNT(*) AS orders,
    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (
            PARTITION BY shipping_mode
        ),
        2
    ) AS percentage_of_method
FROM delivery.eligible_orders
GROUP BY
    shipping_mode,
    scheduled_days,
    actual_days,
    delay_days
ORDER BY
    shipping_mode,
    actual_days,
    scheduled_days;SELECT
    order_region,
    COUNT(*) AS total_orders,
    COUNT(*) FILTER (
        WHERE delay_days > 0
    ) AS late_orders,
    ROUND(
        100.0 * AVG(on_time_flag), 2
    ) AS on_time_percentage,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE delay_days > 0)
        / NULLIF(
            SUM(COUNT(*) FILTER (WHERE delay_days > 0))
                OVER (),
            0
        ),
        2
    ) AS share_of_all_late_orders
FROM delivery.eligible_orders
GROUP BY order_region
ORDER BY late_orders DESC;
WITH method_rates AS (
    SELECT
        shipping_mode,
        AVG(on_time_flag) AS overall_method_rate
    FROM delivery.eligible_orders
    GROUP BY shipping_mode
)
SELECT
    e.order_region,
    COUNT(*) AS total_orders,
    ROUND(
        100.0 * AVG(e.on_time_flag), 2
    ) AS actual_on_time_pct,
    ROUND(
        100.0 * AVG(m.overall_method_rate), 2
    ) AS expected_from_method_mix_pct,
    ROUND(
        100.0 * (
            AVG(e.on_time_flag)
            - AVG(m.overall_method_rate)
        ), 2
    ) AS difference_percentage_points
FROM delivery.eligible_orders AS e
JOIN method_rates AS m
    ON e.shipping_mode = m.shipping_mode
GROUP BY e.order_region
ORDER BY difference_percentage_points;
