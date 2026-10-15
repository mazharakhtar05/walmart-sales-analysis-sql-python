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

