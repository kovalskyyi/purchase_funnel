WITH product_events AS (
  SELECT
    session_id_hash AS session_id,
    product_sku_hash AS product_id,
    ARRAY_AGG(
      STRUCT(
        server_timestamp_epoch_ms AS event_ts,
        product_action AS action
      )
    ) AS events
  FROM `purchase-funnel-project.coveo_raw.browsing_train`
  WHERE event_type = "event_product"
    AND product_action IN ("detail", "add", "remove", "purchase")
    AND product_sku_hash IS NOT NULL
  GROUP BY session_id_hash, product_sku_hash
),

detail_times AS (
  SELECT
    session_id,
    product_id,
    events,
    (
      SELECT MIN(e.event_ts)
      FROM UNNEST(events) AS e
      WHERE e.action = "detail"
    ) AS detail_ts
  FROM product_events
),

detail_paths AS (
  SELECT
    session_id,
    product_id,
    events,
    detail_ts,
    (
      SELECT MAX(e.event_ts)
      FROM UNNEST(events) AS e
      WHERE e.action = "add"
        AND e.event_ts > detail_ts
    ) AS last_add_after_detail_ts
  FROM detail_times
  WHERE detail_ts IS NOT NULL
),

path_outcomes AS (
  SELECT
    session_id,
    product_id,
    last_add_after_detail_ts,
    (
      SELECT e.action
      FROM UNNEST(events) AS e
      WHERE e.action IN ("purchase", "remove")
        AND e.event_ts > last_add_after_detail_ts
      ORDER BY e.event_ts
      LIMIT 1
    ) AS outcome
  FROM detail_paths
),

edges AS (
  SELECT
    "Viewed details" AS source,
    IF(
      last_add_after_detail_ts IS NULL,
      "Did not add to cart",
      "Add to cart"
    ) AS target,
    COUNT(*) AS session_product_pairs
  FROM path_outcomes
  GROUP BY target

  UNION ALL

  SELECT
    "Add to cart" AS source,
    CASE outcome
      WHEN "purchase" THEN "Purchase made"
      WHEN "remove" THEN "Removed from cart"
      ELSE "No recorded outcome"
    END AS target,
    COUNT(*) AS session_product_pairs
  FROM path_outcomes
  WHERE last_add_after_detail_ts IS NOT NULL
  GROUP BY target
)

SELECT
  source,
  target,
  session_product_pairs
FROM edges;