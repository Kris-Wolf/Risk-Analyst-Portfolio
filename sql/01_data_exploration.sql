-- Анализ рисков при выводе средств
-- 01. Первичный анализ данных

SET search_path TO withdrawal_risk;


-- 1. Проверяем количество записей в каждой таблице
SELECT 'users' AS table_name, COUNT(*) AS row_count
FROM users
UNION ALL
SELECT 'transactions', COUNT(*)
FROM transactions
UNION ALL
SELECT 'devices', COUNT(*)
FROM devices
UNION ALL
SELECT 'user_activity', COUNT(*)
FROM user_activity;


-- 2. Проверяем типы и статусы транзакций
SELECT
    transaction_type,
    status,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount
FROM transactions
GROUP BY transaction_type, status
ORDER BY transaction_type, status;


-- 3. Проверяем диапазон дат транзакций
SELECT
    MIN(created_at) AS first_transaction,
    MAX(created_at) AS last_transaction
FROM transactions;


-- 4. Проверяем статусы аккаунтов
SELECT
    account_status,
    COUNT(*) AS users_count
FROM users
GROUP BY account_status;


-- 5. Проверяем страны
SELECT
    country,
    COUNT(*) AS users_count
FROM users
GROUP BY country
ORDER BY users_count DESC;


-- 6. Проверяем наличие пропущенных значений в таблице транзакций
SELECT
    COUNT(*) FILTER (WHERE user_id IS NULL) AS missing_user_id,
    COUNT(*) FILTER (WHERE created_at IS NULL) AS missing_created_at,
    COUNT(*) FILTER (WHERE amount IS NULL) AS missing_amount,
    COUNT(*) FILTER (WHERE status IS NULL) AS missing_status
FROM transactions;
