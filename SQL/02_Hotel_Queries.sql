-- 02_Hotel_Queries.sql
-- Q1: For every user, get user_id and last booked room_no
SELECT u.user_id,
       b.room_no AS last_room_no,
       b.booking_date
FROM users u
LEFT JOIN LATERAL (
  SELECT room_no, booking_date
  FROM bookings
  WHERE user_id = u.user_id
  ORDER BY booking_date DESC
  LIMIT 1
) b ON true;

-- Alternative portable approach (works in MySQL/Postgres using window functions):
/*
SELECT user_id, room_no
FROM (
  SELECT user_id, room_no,
         ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY booking_date DESC) rn
  FROM bookings
) t
WHERE rn = 1;
*/

-- Q2: booking_id and total billing amount of every booking created in November 2021
-- Assumes booking_commercials.item_quantity * items.item_rate is the amount per row
SELECT b.booking_id,
       SUM(bc.item_quantity * i.item_rate) AS total_amount
FROM bookings b
JOIN booking_commercials bc ON bc.booking_id = b.booking_id
JOIN items i ON i.item_id = bc.item_id
WHERE DATE_TRUNC('month', b.booking_date) = DATE '2021-11-01'
-- For MySQL use: WHERE YEAR(b.booking_date)=2021 AND MONTH(b.booking_date)=11
GROUP BY b.booking_id;

-- Q3: bill_id and bill amount of all bills raised in October 2021 having bill amount > 1000
SELECT bc.bill_id,
       SUM(bc.item_quantity * i.item_rate) AS bill_amount
FROM booking_commercials bc
JOIN items i ON i.item_id = bc.item_id
WHERE DATE_TRUNC('month', bc.bill_date) = DATE '2021-10-01'
GROUP BY bc.bill_id
HAVING SUM(bc.item_quantity * i.item_rate) > 1000;

-- Q4: Determine the most ordered and least ordered item of each month of year 2021
-- We'll compute month, item and total_qty, then pick max/min per month
WITH monthly AS (
  SELECT DATE_TRUNC('month', bc.bill_date) AS month_start,
         bc.item_id,
         SUM(bc.item_quantity) AS total_qty
  FROM booking_commercials bc
  WHERE bc.bill_date >= '2021-01-01' AND bc.bill_date < '2022-01-01'
  GROUP BY 1,2
)
-- Most ordered per month
SELECT m.month_start, i.item_name, m.total_qty
FROM (
  SELECT month_start, item_id, total_qty,
         ROW_NUMBER() OVER (PARTITION BY month_start ORDER BY total_qty DESC) rn
  FROM monthly
) m
JOIN items i ON i.item_id = m.item_id
WHERE m.rn = 1
ORDER BY m.month_start;

-- Least ordered per month
SELECT m.month_start, i.item_name, m.total_qty
FROM (
  SELECT month_start, item_id, total_qty,
         ROW_NUMBER() OVER (PARTITION BY month_start ORDER BY total_qty ASC) rn
  FROM monthly
) m
JOIN items i ON i.item_id = m.item_id
WHERE m.rn = 1
ORDER BY m.month_start;

-- Q5: Find the customers with the second highest bill value of each month of 2021
-- Step1: compute bill totals per user per month (assuming bookings -> user)
WITH bill_per_user AS (
  SELECT DATE_TRUNC('month', bc.bill_date) AS month_start,
         b.user_id,
         bc.bill_id,
         SUM(bc.item_quantity * i.item_rate) AS bill_amount
  FROM booking_commercials bc
  JOIN bookings b ON b.booking_id = bc.booking_id
  JOIN items i ON i.item_id = bc.item_id
  WHERE bc.bill_date >= '2021-01-01' AND bc.bill_date < '2022-01-01'
  GROUP BY 1,2,3
),
ranked AS (
  SELECT month_start, user_id, bill_id, bill_amount,
         DENSE_RANK() OVER (PARTITION BY month_start ORDER BY bill_amount DESC) rnk
  FROM bill_per_user
)
SELECT month_start, user_id, bill_id, bill_amount
FROM ranked
WHERE rnk = 2
ORDER BY month_start;
