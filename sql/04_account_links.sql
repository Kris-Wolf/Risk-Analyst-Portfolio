-- Анализ рисков при выводе средств
-- 04. Связи между аккаунтами

SET search_path TO withdrawal_risk;


-- 1. Находим «отпечатки» устройств, используемые несколькими аккаунтами
SELECT
    device_fingerprint,
    COUNT(DISTINCT user_id) AS users_count,
    STRING_AGG(DISTINCT user_id::TEXT, ', ') AS linked_users
FROM devices
GROUP BY device_fingerprint
HAVING COUNT(DISTINCT user_id) > 1
ORDER BY users_count DESC;


-- 2. Находим IP-адреса, используемые несколькими аккаунтами
SELECT
    ip_address,
    COUNT(DISTINCT user_id) AS users_count,
    STRING_AGG(DISTINCT user_id::TEXT, ', ') AS linked_users
FROM devices
WHERE ip_address IS NOT NULL
GROUP BY ip_address
HAVING COUNT(DISTINCT user_id) > 1
ORDER BY users_count DESC;


-- 3. Выявляем пары аккаунтов, использующих одно и то же устройство или IP-адрес
SELECT
    d1.user_id AS user_1,
    d2.user_id AS user_2,
    (d1.device_fingerprint = d2.device_fingerprint) AS same_device,
    (
        d1.ip_address IS NOT NULL
        AND d1.ip_address = d2.ip_address
    ) AS same_ip,
    CASE
        WHEN d1.device_fingerprint = d2.device_fingerprint
             AND d1.ip_address = d2.ip_address
            THEN 'Same device and IP'
        WHEN d1.device_fingerprint = d2.device_fingerprint
            THEN 'Same device'
        ELSE 'Same IP'
    END AS link_type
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
ORDER BY user_1, user_2;
