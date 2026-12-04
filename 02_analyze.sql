-- Run AFTER CSV import. Start with these quality checks.
SELECT COUNT(*) AS item_rows, COUNT(DISTINCT order_id) AS distinct_orders,
       COUNT(*) FILTER (WHERE order_id IS NULL) AS missing_order_ids
FROM delivery.items;

SELECT order_item_id, COUNT(*) AS occurrences
FROM delivery.items GROUP BY order_item_id
HAVING COUNT(*) > 1 OR order_item_id IS NULL;
-- Investigate any rows returned above before claiming final results.

-- An order is usable only when every line agrees on delivery-level fields.
CREATE OR REPLACE VIEW delivery.order_quality AS
SELECT order_id,
       MIN(actual_days) AS actual_days,
       MIN(scheduled_days) AS scheduled_days,
       MIN(delivery_status) AS delivery_status,
       MIN(order_status) AS order_status,
       MIN(shipping_mode) AS shipping_mode,
       MIN(order_region) AS order_region,
       COUNT(*) AS item_rows,
       (order_id IS NOT NULL
        AND COUNT(DISTINCT (actual_days, scheduled_days, delivery_status,
                            order_status, shipping_mode, order_region)) = 1
        AND BOOL_AND(actual_days IS NOT NULL AND actual_days >= 0
          AND scheduled_days IS NOT NULL AND scheduled_days >= 0
          AND delivery_status IS NOT NULL AND order_status IS NOT NULL
          AND shipping_mode IS NOT NULL AND order_region IS NOT NULL)) AS valid_order
FROM delivery.items
GROUP BY order_id;

SELECT * FROM delivery.order_quality WHERE NOT valid_order;

-- Audit statuses BEFORE interpreting KPI exclusions.
SELECT delivery_status, order_status, COUNT(*) AS orders
FROM delivery.order_quality
GROUP BY delivery_status, order_status ORDER BY orders DESC;

-- This is a dataset-defined historical shipping-performance cohort,
-- not independently verified customer receipt. Include known shipping outcomes.
CREATE OR REPLACE VIEW delivery.eligible_orders AS
SELECT *, actual_days - scheduled_days AS delay_days,
       CASE WHEN actual_days <= scheduled_days THEN 1 ELSE 0 END AS on_time_flag
FROM delivery.order_quality
WHERE valid_order
  AND LOWER(delivery_status) IN ('advance shipping','shipping on time','late delivery')
  AND UPPER(order_status) NOT IN ('CANCELED','SUSPECTED_FRAUD');

-- Explicit denominator / exclusion report (missing-ID records form one group).
SELECT COUNT(*) FILTER (WHERE order_id IS NOT NULL) AS source_orders,
       COUNT(*) FILTER (WHERE order_id IS NOT NULL AND NOT valid_order) AS invalid_orders,
       (SELECT COUNT(*) FROM delivery.eligible_orders) AS eligible_orders
FROM delivery.order_quality;

-- First dashboard KPIs. Early shipments count as on time.
SELECT COUNT(*) AS eligible_orders,
       SUM(on_time_flag) AS on_time_orders,
       COUNT(*) FILTER (WHERE delay_days > 0) AS late_orders,
       ROUND(100.0 * AVG(on_time_flag), 2) AS on_time_pct,
       ROUND(AVG(delay_days) FILTER (WHERE delay_days > 0), 2) AS avg_days_late
FROM delivery.eligible_orders;

-- Export this result to CSV for Excel.
SELECT shipping_mode, COUNT(*) AS eligible_orders,
       COUNT(*) FILTER (WHERE delay_days > 0) AS late_orders,
       ROUND(100.0 * AVG(on_time_flag), 2) AS on_time_pct,
       ROUND(AVG(delay_days) FILTER (WHERE delay_days > 0), 2) AS avg_days_late
FROM delivery.eligible_orders
GROUP BY shipping_mode ORDER BY on_time_pct;

-- Compare regions; inspect volumes alongside rates.
SELECT order_region, COUNT(*) AS eligible_orders,
       ROUND(100.0 * AVG(on_time_flag), 2) AS on_time_pct
FROM delivery.eligible_orders
GROUP BY order_region ORDER BY on_time_pct;

-- Check whether supplied status labels agree with calculated timing.
SELECT delivery_status, delay_days, COUNT(*) AS orders
FROM delivery.eligible_orders
GROUP BY delivery_status, delay_days ORDER BY delivery_status, delay_days;
