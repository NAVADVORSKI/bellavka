WITH grouped_orders AS (
    SELECT
        order_date::date AS date,
        SOURCE,
        campaign,
        SUM(total_amount) AS revenue,
        count(DISTINCT order_id) AS orders_amount
    FROM bellavka.orders
    WHERE status = 'Выполнен'
    GROUP BY 
        order_date::date,
        SOURCE,
        campaign
),
grouped_advertising AS (
    SELECT
        ad_id,
        date,
        channel AS SOURCE,
        campaign,
        SUM(spend) AS ad_spend,
        SUM(impressions) AS ad_impressions,
        SUM(clicks) AS ad_clicks
    FROM bellavka.advertising
    GROUP BY
        ad_id,
        date,
        channel,
        campaign
)
SELECT
    COALESCE(ad_id, -1) AS ad_id,
    COALESCE(grouped_orders.date, grouped_advertising.date) AS date,
    COALESCE(grouped_orders.SOURCE, grouped_advertising.SOURCE) AS SOURCE,
    COALESCE(grouped_orders.campaign, grouped_advertising.campaign) AS campaign,
    COALESCE(SUM(grouped_orders.revenue),0) AS revenue,
    COALESCE(SUM(grouped_orders.orders_amount),0) AS orders_amount,
    COALESCE(SUM(grouped_advertising.ad_spend), 0) AS ad_spend,
    COALESCE(SUM(grouped_advertising.ad_impressions), 0) AS ad_impressions,
    COALESCE(SUM(grouped_advertising.ad_clicks), 0) AS ad_clicks
FROM grouped_orders
FULL OUTER JOIN grouped_advertising
    ON grouped_orders.date = grouped_advertising.date
    AND grouped_orders.SOURCE = grouped_advertising.SOURCE
    AND grouped_orders.campaign = grouped_advertising.campaign
GROUP BY
    ad_id,
    COALESCE(grouped_orders.date, grouped_advertising.date),
    COALESCE(grouped_orders.SOURCE, grouped_advertising.SOURCE),
    COALESCE(grouped_orders.campaign, grouped_advertising.campaign)