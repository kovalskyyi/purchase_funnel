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
    AND product_action IN ("add", "purchase")
    AND product_sku_hash IS NOT NULL
  GROUP BY session_id_hash, product_sku_hash
),

add_times AS (
  SELECT
    session_id,
    product_id,
    events,
    (
      SELECT MIN(e.event_ts)
      FROM UNNEST(events) AS e
      WHERE e.action = "add"
    ) AS add_ts
  FROM product_events
),

purchase_paths AS (
  SELECT
    session_id,
    product_id,
    add_ts,
    (
      SELECT MIN(e.event_ts)
      FROM UNNEST(events) AS e
      WHERE e.action = "purchase"
        AND e.event_ts > add_ts
    ) AS purchase_ts
  FROM add_times
  WHERE add_ts IS NOT NULL
)

SELECT
  COUNT(*) AS add_to_cart_pairs,
  COUNTIF(purchase_ts IS NOT NULL) AS purchase_made_pairs
FROM purchase_paths;