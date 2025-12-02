-- 04_Clinic_Queries.sql
-- Q1: Find revenue from each sales_channel in a given year (e.g., 2021)
SELECT sales_channel, SUM(amount) AS revenue
FROM clinic_sales
WHERE DATE_TRUNC('year', datetime) = DATE '2021-01-01'
GROUP BY sales_channel
ORDER BY revenue DESC;

-- Q2: Top 10 most valuable customers for a given year (by total amount)
SELECT cs.uid, c.name, SUM(cs.amount) AS total_spend
FROM clinic_sales cs
JOIN customer c ON c.uid = cs.uid
WHERE DATE_TRUNC('year', cs.datetime) = DATE '2021-01-01'
GROUP BY cs.uid, c.name
ORDER BY total_spend DESC
LIMIT 10;

-- Q3: Month-wise revenue, expense, profit, status for a given year
WITH rev AS (
  SELECT DATE_TRUNC('month', datetime) month_start, SUM(amount) revenue
  FROM clinic_sales
  WHERE DATE_TRUNC('year', datetime) = DATE '2021-01-01'
  GROUP BY 1
),
exp AS (
  SELECT DATE_TRUNC('month', datetime) month_start, SUM(amount) expense
  FROM expenses
  WHERE DATE_TRUNC('year', datetime) = DATE '2021-01-01'
  GROUP BY 1
)
SELECT r.month_start,
       COALESCE(r.revenue,0) AS revenue,
       COALESCE(e.expense,0) AS expense,
       (COALESCE(r.revenue,0) - COALESCE(e.expense,0)) AS profit,
       CASE WHEN COALESCE(r.revenue,0) - COALESCE(e.expense,0) > 0 THEN 'profitable' ELSE 'not-profitable' END AS status
FROM rev r
FULL OUTER JOIN exp e USING (month_start)
ORDER BY month_start;

-- Q4: For each city find the most profitable clinic for a given month
-- Profit per clinic = revenue - expense for that month
WITH sales_m AS (
  SELECT cid, DATE_TRUNC('month', datetime) month_start, SUM(amount) revenue
  FROM clinic_sales
  WHERE DATE_TRUNC('year', datetime) = DATE '2021-01-01'
  GROUP BY 1,2
),
exp_m AS (
  SELECT cid, DATE_TRUNC('month', datetime) month_start, SUM(amount) expense
  FROM expenses
  WHERE DATE_TRUNC('year', datetime) = DATE '2021-01-01'
  GROUP BY 1,2
),
profit_m AS (
  SELECT c.cid, c.city, COALESCE(s.revenue,0) - COALESCE(e.expense,0) AS profit, COALESCE(s.revenue,0) AS revenue, COALESCE(e.expense,0) AS expense, s.month_start
  FROM clinics c
  LEFT JOIN sales_m s ON s.cid = c.cid
  LEFT JOIN exp_m e ON e.cid = c.cid AND e.month_start = s.month_start
  WHERE s.month_start IS NOT NULL
)
SELECT city, cid, profit
FROM (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY city, month_start ORDER BY profit DESC) rn
  FROM profit_m
) t
WHERE rn = 1;

-- Q5: For each state find the second least profitable clinic for a given month
WITH profit_m AS (
  SELECT c.state, c.cid, DATE_TRUNC('month', cs.datetime) month_start,
         SUM(cs.amount) AS revenue,
         COALESCE((SELECT SUM(e.amount) FROM expenses e WHERE e.cid = c.cid AND DATE_TRUNC('month', e.datetime) = DATE_TRUNC('month', cs.datetime)),0) AS expense
  FROM clinics c
  JOIN clinic_sales cs ON cs.cid = c.cid
  WHERE DATE_TRUNC('year', cs.datetime) = DATE '2021-01-01'
  GROUP BY c.state, c.cid, DATE_TRUNC('month', cs.datetime)
),
profit_ranked AS (
  SELECT state, cid, month_start, (revenue - expense) AS profit,
         ROW_NUMBER() OVER (PARTITION BY state, month_start ORDER BY (revenue - expense) ASC) rn_asc
  FROM profit_m
)
SELECT state, month_start, cid, profit
FROM profit_ranked
WHERE rn_asc = 2;
