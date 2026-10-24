SELECT * FROM walmart;

SELECT COUNT(*) FROM walmart;

SELECT DISTINCT payment_method FROM walmart;



-- DROP TABLE walmart;

SELECT
	COUNT(DISTINCT branch)
FROM walmart;

SELECT MAX(quantity) FROM walmart;

-- Business Problems

-- find difference payment method and number of transaction and quantity sold
SELECT
	payment_method,
	COUNT(*) as no_of_payments,
	SUM(quantity) as no_of_qty_sold
FROM walmart
GROUP BY payment_method;



-- identify the highest-rateed category in each branch, displaying the branch, category, avg rating
SELECT *
FROM
(	SELECT
	branch,
	category,
	AVG(rating) as avg_rating,
	RANK() OVER(PARTITION BY branch ORDER BY AVG(rating) DESC) as rank
FROM walmart
GROUP BY 1,2

)
WHERE RANK = 1 ;

-- identify the busiest day for each branch onn the number of transaction
SELECT *
FROM (
    SELECT
        branch,
        TRIM(TO_CHAR(date, 'Day')) AS day_name,
        COUNT(*) AS no_of_transactions,
        RANK() OVER(
            PARTITION BY branch
            ORDER BY COUNT(*) DESC
        ) AS rank
    FROM walmart
    GROUP BY 1, 2
) AS t
WHERE rank = 1;

-- calculate the total quantity of items sold per payment method. List payment_method and total_quantity.
SELECT
	payment_method,
	SUM(quantity) as no_of_qty_sold
FROM walmart
GROUP BY payment_method;

-- determine the avg,min,max rating of category for each city.
--list the city,avg rating,min,rating,maximum rating

SELECT
	city,
	category,
	MIN(rating) as min_rating,
	MAX(rating) as max_rating,
	AVG(rating) as avg_rating
FROM walmart
GROUP BY 1,2;

-- calculate the total profit for each category by considering total profit as 
--(unit price * quantity) list category and total_profit, ordered from highest to lowest profit


SELECT 
	category,
	SUM(total_amount) as total_revenue,
	SUM(total_amount * profit_margin) as profit
	
FROM walmart
GROUP BY 1;

-- Determine the most common payment method for each branch
--- Display branch and the preffered payment method
WITH cte
AS
(
	SELECT
	branch,
	payment_method,
	COUNT(*) as total_transaction,
	RANK() OVER (PARTITION BY branch ORDER BY COUNT(*) DESC) as rank
FROM walmart
GROUP BY 1,2
)
SELECT *
FROM cte
WHERE RANK = 1; 

--categorize sales into 3 group morning,afternoon,evening
-- find out each of the shift and number of invoice

SELECT
	branch,
	
CASE 
	WHEN EXTRACT (HOUR FROM(time::time)) < 12 THEN 'MORNING'
	WHEN EXTRACT (HOUR FROM(time::time)) BETWEEN 12 AND 17 THEN 'AFTERNOON'
	ELSE 'EVENING'
END day_time,
COUNT(*)
FROM walmart
GROUP BY 1,2
ORDER BY 1,3 DESC;


--identify 5 branch with highest decrese ratio in
-- revenue compare to last year (current year 2023 and last year 2022)

-- rdr = last_rev - curr_revenue / ls_rev *100
SELECT
EXTRACT(YEAR FROM date) as formatted_date
FROM walmart

--2022 sale
WITH revenue_2022
AS
(
	SELECT 
	branch,
	SUM(total_amount) as revenue
	FROM walmart
	WHERE EXTRACT(YEAR FROM date) = 2022
	GROUP BY 1
),

revenue_2023
AS
(
	SELECT 
	branch,
	SUM(total_amount) as revenue
	FROM walmart
	WHERE EXTRACT(YEAR FROM date) = 2023
	GROUP BY 1
)

SELECT 
	ls.branch,
	ls.revenue as last_year_revenue,
	cs.revenue as curr_year_revenue,
	ROUND((ls.revenue - cs.revenue)::numeric/ls.revenue::numeric * 100,2) AS revenue_desc_ratio
FROM revenue_2022 as ls
JOIN
revenue_2023 as cs
ON ls.branch = cs.branch
WHERE 
	ls.revenue > cs.revenue

ORDER BY 4 DESC
LIMIT 5;
