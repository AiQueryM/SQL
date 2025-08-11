CREATE DATABASE Customers_transations;
SET SQL_SAFE_UPDATES = 0;
UPDATE customers SET Gender = NULL WHERE Gender = '';
UPDATE customers SET Age = NULL WHERE Age = '';
ALTER TABLE customers MODIFY Age INT NULL;

SELECT * FROM customers;

CREATE TABLE transactions
(date_new DATE,
ID_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));

SELECT*FROM transactions;

#Задание 1.
#Cписок клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период.
SELECT
  ID_client,
  COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS months_with_operations
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY ID_client
HAVING months_with_operations = 12;
#Средний чек за период с 01.06.2015 по 01.06.2016
#Средняя сумма покупок за месяц
#Количество всех операций по клиенту за период
SELECT
  c.Id_client,
  AVG(t.Sum_payment) AS avg_check,
  (SUM(t.Sum_payment) / 12) AS avg_monthly_sum,
  COUNT(t.ID_check) AS total_operations
FROM customers c
JOIN transactions t ON t.ID_client = c.Id_client
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
  AND c.Id_client IN (
    SELECT ID_client
    FROM (
      SELECT
        ID_client,
        COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS months_with_operations
      FROM transactions
      WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
      GROUP BY ID_client
      HAVING months_with_operations = 12
    ) AS clients_full
  )
GROUP BY c.Id_client;

#Задание 2.
#Средняя сумма чека в месяц
#Среднее количество операций в месяц
#Среднее количество клиентов, которые совершали операции
#Долю от общего количества операций за год
#Долю в месяц от общей суммы операций

SELECT
  COUNT(*) AS total_operations_year,
  SUM(Sum_payment) AS total_sum_year
INTO @total_operations_year, @total_sum_year
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01';


SELECT
  DATE_FORMAT(date_new, '%Y-%m') AS month,
  AVG(Sum_payment) AS avg_check_month,
  COUNT(ID_check) AS operations_month,
  COUNT(DISTINCT ID_client) AS clients_month,
  ROUND(COUNT(ID_check) / @total_operations_year, 4) AS operations_share_year,
  ROUND(SUM(Sum_payment) / @total_sum_year, 4) AS sum_share_year
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY month
ORDER BY month;

#Вывести % соотношение M/F/NA в каждом месяце с их долей затрат
SELECT
  month,
  gender,
  operations_count,
  sum_payment,
  ROUND(operations_count / SUM(operations_count) OVER (PARTITION BY month) * 100, 2) AS operations_pct,
  ROUND(sum_payment / SUM(sum_payment) OVER (PARTITION BY month) * 100, 2) AS amount_pct
FROM (
  SELECT
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    COALESCE(c.Gender, 'NA') AS gender,
    COUNT(t.ID_check) AS operations_count,
    SUM(t.Sum_payment) AS sum_payment
  FROM transactions t
  LEFT JOIN customers c ON t.ID_client = c.Id_client
  WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
  GROUP BY month, gender
) AS monthly_gender_stats
ORDER BY month, gender;

#Задание 3.
#Возрастные группы клиентов с шагом 10 лет
SELECT
  Id_client,
  CASE
    WHEN age IS NULL THEN 'No Age'
    WHEN age < 10 THEN '0-9'
    WHEN age < 20 THEN '10-19'
    WHEN age < 30 THEN '20-29'
    WHEN age < 40 THEN '30-39'
    WHEN age < 50 THEN '40-49'
    WHEN age < 60 THEN '50-59'
    WHEN age < 70 THEN '60-69'
    ELSE '70+'
  END AS age_group
FROM customers;

#По возрастным группам: Cумма и количество операций за весь период.
SELECT
  age_group,
  total_operations,
  total_sum_payment,
  avg_payment,
  ROUND(100 * total_operations / total_operations_all, 2) AS operations_pct_of_total,  
  ROUND(100 * total_sum_payment / total_sum_all, 2) AS sum_pct_of_total             
FROM (
  SELECT
    CASE
      WHEN c.age IS NULL THEN 'No Age'
      WHEN c.age < 10 THEN '0-9'
      WHEN c.age < 20 THEN '10-19'
      WHEN c.age < 30 THEN '20-29'
      WHEN c.age < 40 THEN '30-39'
      WHEN c.age < 50 THEN '40-49'
      WHEN c.age < 60 THEN '50-59'
      WHEN c.age < 70 THEN '60-69'
      ELSE '70+'
    END AS age_group,
    COUNT(t.ID_check) AS total_operations,
    SUM(t.Sum_payment) AS total_sum_payment,
    ROUND(AVG(t.Sum_payment), 2) AS avg_payment,
    SUM(COUNT(t.ID_check)) OVER () AS total_operations_all,
    SUM(SUM(t.Sum_payment)) OVER () AS total_sum_all
  FROM transactions t
  LEFT JOIN customers c ON t.ID_client = c.Id_client
  WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
  GROUP BY age_group
) AS agg
ORDER BY age_group;

#Сводка поквартальная
SELECT
  age_group,
  quarter,
  operations_qtr,
  sum_payment_qtr,
  ROUND(avg_payment_qtr, 2) AS avg_payment_qtr,
  total_ops_qtr,
  total_sum_qtr,
  ROUND(100 * operations_qtr / total_ops_qtr, 2) AS operations_pct_quarter,
  ROUND(100 * sum_payment_qtr / total_sum_qtr, 2) AS sum_pct_quarter
FROM (
  SELECT
    age_group,
    CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter,
    COUNT(t.ID_check) AS operations_qtr,
    SUM(t.Sum_payment) AS sum_payment_qtr,
    AVG(t.Sum_payment) AS avg_payment_qtr,
    SUM(COUNT(t.ID_check)) OVER (PARTITION BY CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new))) AS total_ops_qtr,
    SUM(SUM(t.Sum_payment)) OVER (PARTITION BY CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new))) AS total_sum_qtr
  FROM (
    SELECT
      t.*,
      CASE
        WHEN c.age IS NULL THEN 'No Age'
        WHEN c.age < 10 THEN '0-9'
        WHEN c.age < 20 THEN '10-19'
        WHEN c.age < 30 THEN '20-29'
        WHEN c.age < 40 THEN '30-39'
        WHEN c.age < 50 THEN '40-49'
        WHEN c.age < 60 THEN '50-59'
        WHEN c.age < 70 THEN '60-69'
        ELSE '70+'
      END AS age_group
    FROM transactions t
    LEFT JOIN customers c ON t.ID_client = c.Id_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
  ) AS t
  GROUP BY age_group, quarter
) AS quarterly_stats
ORDER BY age_group, quarter;
