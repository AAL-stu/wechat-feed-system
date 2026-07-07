-- ========================================
-- Day1 建表练习模板
--
-- 提示：搜索 TODO 完成填空
-- 完成后执行：docker exec -i feed-mysql-master mysql -uroot -p123456 feed_db < schema.sql
-- ========================================

CREATE DATABASE IF NOT EXISTS feed_db DEFAULT CHARSET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE feed_db;

-- ----------------------------------------
-- 1. 用户表
-- 提示：主键用 BIGINT AUTO_INCREMENT
-- ----------------------------------------
CREATE TABLE `user` (
    `id`             BIGINT       NOT NULL AUTO_INCREMENT,
    `name`           VARCHAR(64)  NOT NULL COMMENT '昵称',
    `avatar`         VARCHAR(255) DEFAULT '' COMMENT '头像URL',
    `is_big_v`       TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '0=普通 1=大V',
    `follower_count` INT          NOT NULL DEFAULT 0 COMMENT '粉丝数',
    `created_at`     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户表';

-- ----------------------------------------
-- 2. 关注关系表
-- TODO: 补全字段和约束
-- 提示：
--   - 需要 user_id（关注者）和 target_user_id（被关注者）
--   - 需要联合唯一索引防止重复关注
--   - created_at 记录关注时间
-- ----------------------------------------
CREATE TABLE `follow_relation` (
    `id`              BIGINT   NOT NULL AUTO_INCREMENT,
    -- TODO: 在这里补全字段
    PRIMARY KEY (`id`)
    -- TODO: 在这里补全索引
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='关注关系表';

-- ----------------------------------------
-- 3. 屏蔽关系表
-- TODO: 参照关注关系表，自己写完整建表语句
-- ----------------------------------------
-- TODO: 写出 CREATE TABLE block_relation ...

-- ----------------------------------------
-- 4. 动态主表
-- ----------------------------------------
CREATE TABLE `feed_post` (
    `id`            BIGINT  NOT NULL AUTO_INCREMENT,
    `user_id`       BIGINT  NOT NULL COMMENT '发帖用户',
    `content`       TEXT    NOT NULL COMMENT '动态内容',
    `like_count`    INT     NOT NULL DEFAULT 0,
    `comment_count` INT     NOT NULL DEFAULT 0,
    `created_at`    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
    -- TODO: 添加 (user_id, created_at DESC) 联合索引
    -- 提示：KEY `idx_user_created` (...)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='动态主表';

-- ----------------------------------------
-- 5. 收件箱（推模式）
-- TODO: 补全字段和索引
-- 提示：
--   - user_id: 接收者（谁的收件箱）
--   - post_id: 动态ID
--   - from_user_id: 发帖者
--   - created_at: 排序用的时间戳
--   - 核心索引：(user_id, created_at DESC)
-- ----------------------------------------
CREATE TABLE `feed_inbox` (
    `id`           BIGINT   NOT NULL AUTO_INCREMENT,
    -- TODO: 补全字段
    PRIMARY KEY (`id`)
    -- TODO: 补全索引
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='收件箱（推模式）';

-- ----------------------------------------
-- 6. 发件箱（拉模式-大V专用）
-- TODO: 参照收件表结构，自己写完整建表语句
-- 提示：不需要 from_user_id（user_id 就是发帖者本人）
-- ----------------------------------------
-- TODO: 写出 CREATE TABLE feed_outbox ...
