-- Анализ рисков при выводе средств
-- 02. Анализ транзакций

SET search_path TO withdrawal_risk;


-- 1. Сводка транзакций по типу и статусу
SELECT
    transaction_type,
    status,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount,
    ROUND(AVG(amount), 2) AS avg_amount
FROM transactions
GROUP BY transaction_type, status
ORDER BY transaction_type, status;


-- 2. Успешные выводы по каждому пользователю
SELECT
    user_id,
    COUNT(*) AS withdrawal_count,
    SUM(amount) AS total_withdrawal_amount,
    ROUND(AVG(amount), 2) AS avg_withdrawal_amount,
    MIN(amount) AS min_withdrawal,
    MAX(amount) AS max_withdrawal
FROM transactions
WHERE transaction_type = 'withdrawal'
  AND status = 'success'
GROUP BY user_id
ORDER BY total_withdrawal_amount DESC;


-- 3. Успешные депозиты по каждому пользователю
SELECT
    user_id,
    COUNT(*) AS deposit_count,
    SUM(amount) AS total_deposit_amount,
    ROUND(AVG(amount), 2) AS avg_deposit_amount
FROM transactions
WHERE transaction_type = 'deposit'
  AND status = 'success'
GROUP BY user_id
ORDER BY total_deposit_amount DESC;


-- 4. Все транзакции пользователей с наибольшей суммой выводов
SELECT
    user_id,
    transaction_id,
    created_at,
    transaction_type,
    amount,
    status
FROM transactions
WHERE user_id IN (3, 4, 9)
ORDER BY user_id, created_at;


-- 5. Сводка успешных выводов по дням
SELECT
    DATE(created_at) AS transaction_date,
    COUNT(*) AS withdrawal_count,
    SUM(amount) AS total_withdrawals,
    ROUND(AVG(amount), 2) AS avg_withdrawal
FROM transactions
WHERE transaction_type = 'withdrawal'
  AND status = 'success'
GROUP BY DATE(created_at)
ORDER BY transaction_date;


-- 6. Неудачные и отмененные выводы
SELECT
    user_id,
    transaction_id,
    created_at,
    amount,
    status
FROM transactions
WHERE transaction_type = 'withdrawal'
  AND status IN ('failed', 'cancelled')
ORDER BY created_at;
