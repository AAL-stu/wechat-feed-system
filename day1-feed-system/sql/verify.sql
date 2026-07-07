-- ========================================
-- Day1 验证脚本 — 建完表后执行
-- source verify.sql
-- ========================================

USE feed_db;

-- 1. 检查所有表
SELECT '=== 表清单 ===' AS '';
SHOW TABLES;

-- 2. 检查每张表的行数
SELECT '=== 数据行数 ===' AS '';
SELECT 'user' AS tbl, COUNT(*) AS cnt FROM `user`
UNION ALL SELECT 'follow_relation', COUNT(*) FROM follow_relation
UNION ALL SELECT 'block_relation', COUNT(*) FROM block_relation
UNION ALL SELECT 'feed_post', COUNT(*) FROM feed_post
UNION ALL SELECT 'feed_inbox', COUNT(*) FROM feed_inbox
UNION ALL SELECT 'feed_outbox', COUNT(*) FROM feed_outbox;

-- 3. 检查 feed_inbox 的索引（最关键的索引）
SELECT '=== feed_inbox 索引 ===' AS '';
SHOW INDEX FROM feed_inbox;

-- 4. 模拟查询：用户1的推模式 Feed
SELECT '=== 用户1的推模式Feed ===' AS '';
SELECT i.created_at, u.name AS from_name, p.content
FROM feed_inbox i
JOIN feed_post p ON i.post_id = p.id
JOIN user u ON i.from_user_id = u.id
WHERE i.user_id = 1
ORDER BY i.created_at DESC;

-- 5. 模拟查询：用户1关注的大V动态（推拉结合：先查关注关系，再筛大V，最后拉 outbox）
--    注意：教程文档 day1-b.md 第 4.2 节题目 2 用的是硬编码 `WHERE o.user_id IN (6,7,8,9)`——
--    那是为了让你先理解 JOIN。这里 verify.sql 用嵌套子查询，是因为：
--    1. 实际业务里我们不知道用户1关注了哪些大V，必须从 follow_relation 查
--    2. 还要过滤出 is_big_v=1（用户1可能关注了普通人，普通人的 outbox 是空的）
--    两种写法结果一样，子查询写法更接近真实业务。
SELECT '=== 用户1关注的大V动态 ===' AS '';
SELECT o.created_at, u.name, p.content
FROM feed_outbox o
JOIN feed_post p ON o.post_id = p.id
JOIN user u ON o.user_id = u.id
WHERE o.user_id IN (
    SELECT target_user_id
    FROM follow_relation
    WHERE user_id = 1
      AND target_user_id IN (SELECT id FROM user WHERE is_big_v = 1)
)
ORDER BY o.created_at DESC;

-- 6. 合并查询：完整 Feed 流
SELECT '=== 用户1的完整Feed ===' AS '';
(
  SELECT i.created_at, p.content, u.name, 'push' AS source
  FROM feed_inbox i
  JOIN feed_post p ON i.post_id = p.id
  JOIN user u ON i.from_user_id = u.id
  WHERE i.user_id = 1
)
UNION ALL
(
  SELECT o.created_at, p.content, u.name, 'pull' AS source
  FROM feed_outbox o
  JOIN feed_post p ON o.post_id = p.id
  JOIN user u ON o.user_id = u.id
  WHERE o.user_id IN (
      SELECT target_user_id FROM follow_relation
      WHERE user_id = 1
        AND target_user_id IN (SELECT id FROM user WHERE is_big_v = 1)
  )
)
ORDER BY created_at DESC;

SELECT '=== 验证完成 ===' AS '';
