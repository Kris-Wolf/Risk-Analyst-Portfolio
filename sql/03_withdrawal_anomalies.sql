-- Анализ рисков при выводе средств
-- 03. Подозрительные выводы средств

SET search_path TO withdrawal_risk;


-- 1. Выявляем пользователей с крупными успешными выводами
SELECT
    user_id,
    COUNT(*) AS withdrawal_count,
    SUM(amount) AS total_withdrawals,
    ROUND(AVG(amount), 2) AS avg_withdrawal,
    MAX(amount) AS max_withdrawal
FROM transactions
WHERE transaction_type = 'withdrawal'
  AND status = 'success'
GROUP BY user_id
HAVING SUM(amount) >= 1000
ORDER BY total_withdrawals DESC;


-- 2. Сравниваем возраст аккаунта и объем вывода средств
SELECT
    u.user_id,
    u.registration_date,
    CURRENT_DATE - u.registration_date AS account_age_days,
    COUNT(t.transaction_id) AS withdrawal_count,
    SUM(t.amount) AS total_withdrawals
FROM users u
JOIN transactions t
    ON u.user_id = t.user_id
WHERE t.transaction_type = 'withdrawal'
  AND t.status = 'success'
GROUP BY
    u.user_id,
    u.registration_date
HAVING CURRENT_DATE - u.registration_date <= 14
ORDER BY total_withdrawals DESC;


-- 3. Выявляем внезапное увеличение сумм выводов
WITH withdrawal_history AS (
    SELECT
        user_id,
        created_at,
        amount,
        AVG(amount) OVER (
            PARTITION BY user_id
            ORDER BY created_at
            ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
        ) AS previous_avg_withdrawal
    FROM transactions
    WHERE transaction_type = 'withdrawal'
      AND status = 'success'
)
SELECT
    user_id,
    created_at,
    amount,
    ROUND(previous_avg_withdrawal, 2) AS previous_avg_withdrawal,
    ROUND(amount / NULLIF(previous_avg_withdrawal, 0), 2)
        AS increase_ratio
FROM withdrawal_history
WHERE previous_avg_withdrawal IS NOT NULL
  AND amount >= previous_avg_withdrawal * 3
ORDER BY increase_ratio DESC;


-- 4. Смотрим на интервалы между успешными выводами
WITH withdrawal_intervals AS (
    SELECT
        user_id,
        created_at,
        amount,
        LAG(created_at) OVER (
            PARTITION BY user_id
            ORDER BY created_at
        ) AS previous_withdrawal_at
    FROM transactions
    WHERE transaction_type = 'withdrawal'
      AND status = 'success'
)
SELECT
    user_id,
    previous_withdrawal_at,
    created_at AS current_withdrawal_at,
    amount,
    created_at - previous_withdrawal_at AS time_between_withdrawals
FROM withdrawal_intervals
WHERE previous_withdrawal_at IS NOT NULL
ORDER BY user_id, created_at;


-- 5. Сравниваем успешные депозиты и выводы по пользователям
WITH deposits AS (
    SELECT
        user_id,
        SUM(amount) AS total_deposits
    FROM transactions
    WHERE transaction_type = 'deposit'
      AND status = 'success'
    GROUP BY user_id
),
withdrawals AS (
    SELECT
        user_id,
        SUM(amount) AS total_withdrawals
    FROM transactions
    WHERE transaction_type = 'withdrawal'
      AND status = 'success'
    GROUP BY user_id
)
SELECT
    u.user_id,
    COALESCE(d.total_deposits, 0) AS total_deposits,
    COALESCE(w.total_withdrawals, 0) AS total_withdrawals,
    COALESCE(w.total_withdrawals, 0)
      - COALESCE(d.total_deposits, 0) AS withdrawal_deposit_difference
FROM users u
LEFT JOIN deposits d
    ON u.user_id = d.user_id
LEFT JOIN withdrawals w
    ON u.user_id = w.user_id
ORDER BY withdrawal_deposit_difference DESC;
