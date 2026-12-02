-- -- Анализ рисков при выводе средств
-- 05. Оценка рисков

SET search_path TO withdrawal_risk;


WITH withdrawal_stats AS (
    SELECT
        user_id,
        COUNT(*) AS withdrawal_count,
        SUM(amount) AS total_withdrawals,
        AVG(amount) AS avg_withdrawal
    FROM transactions
    WHERE transaction_type = 'withdrawal'
      AND status = 'success'
    GROUP BY user_id
),
activity_stats AS (
    SELECT
        user_id,
        SUM(sessions_count) AS total_sessions,
        SUM(actions_count) AS total_actions
    FROM user_activity
    GROUP BY user_id
),
device_links AS (
    SELECT
        d1.user_id AS user_1,
        d2.user_id AS user_2
    FROM devices d1
    JOIN devices d2
        ON d1.user_id < d2.user_id
       AND (
            d1.device_fingerprint = d2.device_fingerprint
            OR (
                d1.ip_address IS NOT NULL
                AND d1.ip_address = d2.ip_address
            )
       )
),
linked_users AS (
    SELECT user_1 AS user_id FROM device_links
    UNION
    SELECT user_2 AS user_id FROM device_links
),
risk_features AS (
    SELECT
        u.user_id,
        u.country,
        u.account_status,
        CURRENT_DATE - u.registration_date AS account_age_days,
        COALESCE(w.withdrawal_count, 0) AS withdrawal_count,
        COALESCE(w.total_withdrawals, 0) AS total_withdrawals,
        COALESCE(w.avg_withdrawal, 0) AS avg_withdrawal,
        COALESCE(a.total_sessions, 0) AS total_sessions,
        COALESCE(a.total_actions, 0) AS total_actions,
        CASE
            WHEN l.user_id IS NOT NULL THEN 'Yes'
            ELSE 'No'
        END AS has_account_link
    FROM users u
    LEFT JOIN withdrawal_stats w ON u.user_id = w.user_id
    LEFT JOIN activity_stats a ON u.user_id = a.user_id
    LEFT JOIN linked_users l ON u.user_id = l.user_id
),
scored_users AS (
    SELECT
        *,
        CASE
            WHEN account_age_days <= 7 THEN 3
            WHEN account_age_days <= 14 THEN 2
            ELSE 0
        END
        +
        CASE
            WHEN total_withdrawals >= 2000 THEN 3
            WHEN total_withdrawals >= 1000 THEN 2
            ELSE 0
        END
        +
        CASE
            WHEN withdrawal_count > 5 THEN 2
            ELSE 0
        END
        +
        CASE
            WHEN total_actions > 100 THEN 1
            ELSE 0
        END AS risk_score
    FROM risk_features
)
SELECT
    *,
    CASE
        WHEN risk_score >= 6 THEN 'High'
        WHEN risk_score >= 3 THEN 'Medium'
        ELSE 'Low'
    END AS risk_level
FROM scored_users
ORDER BY risk_score DESC, total_withdrawals DESC;
