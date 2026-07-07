-- ========================================
-- Day5 下午：索引优化实战脚本
-- 用途：分析高频查询的执行计划，设计覆盖索引
-- ========================================

USE feed_db;

-- ============================================
-- 第一部分：EXPLAIN 分析（优化前）
-- ============================================

-- 查询1：Feed流读取 — inbox（最高频）
-- WHERE user_id = ? ORDER BY created_at DESC LIMIT 20
EXPLAIN SELECT i.*, p.content, u.name AS from_user_name
FROM feed_inbox i
JOIN feed_post p ON i.post_id = p.id
JOIN `user` u ON i.from_user_id = u.id
WHERE i.user_id = 1
ORDER BY i.is_pinned DESC, i.created_at DESC
LIMIT 20;

-- 查询2：大V发件箱批量读取
-- WHERE user_id IN (...) ORDER BY created_at DESC LIMIT 20
EXPLAIN SELECT o.*, p.content, u.name AS user_name
FROM feed_outbox o
JOIN feed_post p ON o.post_id = p.id
JOIN `user` u ON o.user_id = u.id
WHERE o.user_id IN (2, 3, 4, 5, 6)
ORDER BY o.created_at DESC
LIMIT 20;

-- 查询3：补拉遗漏帖子
-- WHERE user_id IN (...) AND created_at > ? ORDER BY created_at DESC
EXPLAIN SELECT p.*, u.name AS user_name
FROM feed_post p
JOIN `user` u ON p.user_id = u.id
WHERE p.user_id IN (7, 8, 9, 10)
AND p.created_at > '2026-07-01 00:00:00'
AND (p.visible_until IS NULL OR p.visible_until > NOW())
ORDER BY p.created_at DESC
LIMIT 20;

-- 查询4：写扩散时查询活跃粉丝
EXPLAIN SELECT f.user_id
FROM follow_relation f
JOIN `user` u ON f.user_id = u.id
WHERE f.target_user_id = 1
AND u.last_active_at > DATE_SUB(NOW(), INTERVAL 24 HOUR);

-- ============================================
-- 第二部分：创建优化索引
-- ============================================

-- 优化1：feed_inbox 覆盖索引
-- 原索引 idx_user_created(user_id, created_at DESC) 不含 is_pinned
-- 新索引支持 ORDER BY is_pinned DESC, created_at DESC
ALTER TABLE feed_inbox ADD INDEX idx_user_pinned_created (user_id, is_pinned DESC, created_at DESC);

-- 优化2：feed_inbox 加入 from_user_id（减少 JOIN 回表）
ALTER TABLE feed_inbox ADD INDEX idx_user_pinned_created_from (user_id, is_pinned DESC, created_at DESC, from_user_id, post_id);

-- 优化3：follow_relation 查询粉丝列表优化
-- 原索引 idx_target(target_user_id) 单列，无法覆盖 last_active_at JOIN
ALTER TABLE follow_relation ADD INDEX idx_target_user (target_user_id, user_id);

-- 优化4：feed_post 补拉查询优化
-- 原索引 idx_user_created(user_id, created_at DESC)，需加 visible_until
ALTER TABLE feed_post ADD INDEX idx_user_created_visible (user_id, created_at DESC, visible_until);

-- 优化5：user 表活跃时间索引（分层推送查询用）
ALTER TABLE `user` ADD INDEX idx_last_active (last_active_at);

-- ============================================
-- 第三部分：EXPLAIN 分析（优化后）
-- ============================================

-- 重新执行查询1-4的 EXPLAIN，对比 rows 和 Extra 列

-- 查询1（优化后）
EXPLAIN SELECT i.*, p.content, u.name AS from_user_name
FROM feed_inbox i
JOIN feed_post p ON i.post_id = p.id
JOIN `user` u ON i.from_user_id = u.id
WHERE i.user_id = 1
ORDER BY i.is_pinned DESC, i.created_at DESC
LIMIT 20;

-- 查询2（优化后）
EXPLAIN SELECT o.*, p.content, u.name AS user_name
FROM feed_outbox o
JOIN feed_post p ON o.post_id = p.id
JOIN `user` u ON o.user_id = u.id
WHERE o.user_id IN (2, 3, 4, 5, 6)
ORDER BY o.created_at DESC
LIMIT 20;

-- ============================================
-- 第四部分：性能对比（压测前后数据）
-- ============================================

-- 查看 feed_inbox 索引使用统计
SELECT
    INDEX_NAME,
    SEQ_IN_INDEX,
    COLUMN_NAME,
    CARDINALITY
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'feed_db'
AND TABLE_NAME = 'feed_inbox'
ORDER BY INDEX_NAME, SEQ_IN_INDEX;

-- 查看全表扫描风险
SELECT TABLE_NAME, ROWS_READ, ROWS_CHANGED
FROM performance_schema.table_io_waits_summary_by_table
WHERE OBJECT_SCHEMA = 'feed_db'
ORDER BY ROWS_READ DESC
LIMIT 10;

-- 查看慢查询
SHOW VARIABLES LIKE 'slow_query%';
SHOW VARIABLES LIKE 'long_query_time';

-- 开启慢查询日志（压测时使用）
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 0.1;  -- 100ms 以上记录

-- ============================================
-- 第五部分：索引维护
-- ============================================

-- 查看索引碎片
SELECT TABLE_NAME, DATA_FREE / 1024 / 1024 AS碎片_MB
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'feed_db'
AND DATA_FREE > 0;

-- 重建表（消除碎片，压测后执行）
-- OPTIMIZE TABLE feed_inbox;
-- OPTIMIZE TABLE feed_post;
-- OPTIMIZE TABLE feed_outbox;
