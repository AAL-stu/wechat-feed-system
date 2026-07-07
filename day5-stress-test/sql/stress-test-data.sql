-- ========================================
-- Feed 流系统 — 压测数据准备
-- 用途：Day5 全链路压测前准备大量用户和关注关系
-- 执行：mysql --default-character-set=utf8mb4 -uroot -p123456 feed_db < stress-test-data.sql
-- ========================================

USE feed_db;

-- 清空旧数据
TRUNCATE `block_relation`;
TRUNCATE `feed_inbox`;
TRUNCATE `feed_outbox`;
TRUNCATE `feed_post`;
TRUNCATE `follow_relation`;
TRUNCATE `user`;

-- ----------------------------------------
-- 1. 用户：100个普通用户 + 5个大V + 1个测试用户
-- ----------------------------------------
INSERT INTO `user` (`id`, `name`, `is_big_v`, `follower_count`, `last_active_at`) VALUES
-- 测试主用户（JMeter用）
(1, '测试用户', 0, 80, NOW()),
-- 5个大V（id 2-6）
(2, '科技博主A', 1, 15000, NOW()),
(3, '科技博主B', 1, 25000, NOW()),
(4, '科技博主C', 1, 8000,  NOW()),
(5, '科技博主D', 1, 50000, NOW()),
(6, '科技博主E', 1, 12000, NOW()),
-- 100个普通用户（id 7-106）
(7, '用户007', 0, 12, NOW()),
(8, '用户008', 0, 23, NOW()),
(9, '用户009', 0, 5,  NOW()),
(10,'用户010', 0, 45, NOW());

-- 批量生成剩余90个普通用户（id 11-100）
INSERT INTO `user` (`id`, `name`, `is_big_v`, `follower_count`, `last_active_at`)
SELECT
    n + 10,
    CONCAT('用户', LPAD(n + 10, 3, '0')),
    0,
    FLOOR(1 + RAND() * 50),
    DATE_SUB(NOW(), INTERVAL FLOOR(RAND() * 48) HOUR)
FROM (
    SELECT a.N + b.N * 10 + 1 AS n
    FROM
        (SELECT 0 AS N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) a,
        (SELECT 0 AS N UNION SELECT 1 UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5 UNION SELECT 6 UNION SELECT 7 UNION SELECT 8 UNION SELECT 9) b
) nums
WHERE n + 10 <= 100;

-- ----------------------------------------
-- 2. 关注关系：每个普通用户关注 ~30 人（含大V）
-- ----------------------------------------
-- 用户1 关注所有大V + 前25个普通用户
INSERT INTO `follow_relation` (`user_id`, `target_user_id`)
SELECT 1, id FROM `user` WHERE id BETWEEN 2 AND 30;

-- 每个普通用户关注所有大V
INSERT INTO `follow_relation` (`user_id`, `target_user_id`)
SELECT u.id, v.id
FROM `user` u, `user` v
WHERE u.id BETWEEN 7 AND 100
AND v.id BETWEEN 2 AND 6
AND NOT EXISTS (
    SELECT 1 FROM `follow_relation` f
    WHERE f.user_id = u.id AND f.target_user_id = v.id
);

-- 每个普通用户随机关注 ~25 个其他普通用户
INSERT INTO `follow_relation` (`user_id`, `target_user_id`)
SELECT u.id, v.id
FROM `user` u, `user` v
WHERE u.id BETWEEN 7 AND 100
AND v.id BETWEEN 7 AND 100
AND u.id != v.id
AND RAND() < 0.25
AND NOT EXISTS (
    SELECT 1 FROM `follow_relation` f
    WHERE f.user_id = u.id AND f.target_user_id = v.id
);

-- 同步 follower_count
UPDATE `user` u SET follower_count = (
    SELECT COUNT(*) FROM `follow_relation` f WHERE f.target_user_id = u.id
);

-- ----------------------------------------
-- 3. 初始帖子：每个用户 2-5 条
-- ----------------------------------------

-- 3.1 先生成 feed_post 帖子（普通用户每人 3 条，大V 每人 5 条）
INSERT INTO `feed_post` (`user_id`, `content`, `created_at`)
SELECT
    u.id,
    CONCAT('压测帖子 - 用户', u.id, '的第', seq.n, '条'),
    DATE_SUB(NOW(), INTERVAL FLOOR(RAND() * 48) HOUR)
FROM `user` u
CROSS JOIN (SELECT 1 AS n UNION SELECT 2 UNION SELECT 3) seq
WHERE u.is_big_v = 0;

INSERT INTO `feed_post` (`user_id`, `content`, `created_at`)
SELECT
    u.id,
    CONCAT('大V动态 - ', u.id, '第', seq.n, '条'),
    DATE_SUB(NOW(), INTERVAL FLOOR(RAND() * 48) HOUR)
FROM `user` u
CROSS JOIN (SELECT 1 AS n UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5) seq
WHERE u.is_big_v = 1;

-- 3.2 大V帖子（拉模式 outbox）
INSERT INTO `feed_outbox` (`user_id`, `post_id`, `created_at`)
SELECT
    u.id,
    p.id,
    p.created_at
FROM `user` u
JOIN `feed_post` p ON p.user_id = u.id
WHERE u.is_big_v = 1;

-- 普通用户帖子 → 写入部分粉丝的 inbox（模拟推模式）
-- 只给前30个活跃粉丝写 inbox（简化）
INSERT INTO `feed_inbox` (`user_id`, `post_id`, `from_user_id`, `created_at`)
SELECT
    f.user_id,
    p.id,
    p.user_id,
    p.created_at
FROM `feed_post` p
JOIN `follow_relation` f ON f.target_user_id = p.user_id
JOIN `user` poster ON p.user_id = poster.id
WHERE poster.is_big_v = 0
AND f.user_id <= 30
AND p.created_at > DATE_SUB(NOW(), INTERVAL 72 HOUR)
AND p.user_id = poster.id;

-- ----------------------------------------
-- 4. 验证
-- ----------------------------------------
SELECT '用户数' AS metric, COUNT(*) AS cnt FROM `user`
UNION ALL
SELECT '普通用户', COUNT(*) FROM `user` WHERE is_big_v = 0
UNION ALL
SELECT '大V', COUNT(*) FROM `user` WHERE is_big_v = 1
UNION ALL
SELECT '关注关系', COUNT(*) FROM `follow_relation`
UNION ALL
SELECT '帖子数', COUNT(*) FROM `feed_post`
UNION ALL
SELECT 'inbox记录', COUNT(*) FROM `feed_inbox`
UNION ALL
SELECT 'outbox记录', COUNT(*) FROM `feed_outbox`;
