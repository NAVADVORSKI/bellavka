	SELECT 

		--fact orders

		orders.order_id,
		order_date,
		status,

		--advertising

		SOURCE,
		campaign,
		payment_method,
		delivery_method,

		--order details

		orders_items.product_name,
		orders_items.category ,
		orders_items."size" ,
		orders_items.color,
		delivery_cost,
		subtotal,
		total_amount,
		quantity,
		price,
		cost_price * quantity AS total_cost_price,
		--metrics
	/*
	 * Так как в таблице orders приведена стоимость всего заказа, для корректного расчета маржинальности вычисляется пропорция:
	 * берется сумма всего заказа, от нее вычисляется доля определенного товара из таблицы order_items, далее умножается на 
	 * конечную цену с учетом дисконта
	 */
		round(
		    ((price - delivery_cost) * quantity / NULLIF(subtotal, 0)::float * total_amount)::numeric, -- без учета доставки
		    2
		) AS total_price,

		--clients information
		
		clients.country,
		clients.city,
		clients.first_name ,
		clients.last_name ,
		clients.age,
		clients.gender
	FROM bellavka.orders
	LEFT JOIN bellavka.orders_items
	ON orders_items.order_id = orders.order_id
	LEFT JOIN bellavka.clients ON clients.client_id = orders.client_id 

/*
 * Функция для генерации календаря на основе минимальной и максимальной дат из таблиц
 * orders и orders_items
 */
CREATE OR REPLACE FUNCTION bellavka.generate_calendar_between_tables()
RETURNS TABLE(
    calendar_date DATE,
    year_number INTEGER,
    week_number INTEGER,
    month_number INTEGER,
    month_name TEXT,
    day_name TEXT
) AS $$
    WITH date_bounds AS (
        SELECT 
            LEAST(
                COALESCE(MIN(a.order_date), CURRENT_DATE),
                COALESCE(MIN(b.date), CURRENT_DATE)
            ) AS min_date,
            GREATEST(
                COALESCE(MAX(a.order_date), CURRENT_DATE),
                COALESCE(MAX(b.date), CURRENT_DATE)
            ) AS max_date
        FROM bellavka.orders a, bellavka.advertising b
    )
    SELECT 
        generate_series::DATE AS calendar_date,
        EXTRACT(YEAR FROM generate_series)::INTEGER AS year_number,
        EXTRACT(WEEK FROM generate_series)::INTEGER AS week_number,
        EXTRACT(MONTH FROM generate_series)::INTEGER AS month_number,
        TO_CHAR(generate_series, 'Month') AS month_name,
        TO_CHAR(generate_series, 'Day') AS day_name
    FROM generate_series(
        (SELECT min_date FROM date_bounds), 
        (SELECT max_date FROM date_bounds), 
        '1 day'::INTERVAL
    );
$$ LANGUAGE sql;
CREATE TABLE bellavka.calendar_dim AS
SELECT * FROM bellavka.generate_calendar_between_tables();
