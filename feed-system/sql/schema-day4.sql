-- Day4-a Schema变更：三天可见 + 置顶
ALTER TABLE feed_post
    ADD COLUMN `visible_until` DATETIME DEFAULT NULL
        COMMENT '过期时间，NULL=永久可见（三天可见功能）'
        AFTER `comment_count`,
    ADD KEY `idx_visible_until` (`visible_until`);

ALTER TABLE feed_inbox
    ADD COLUMN `is_pinned` TINYINT(1) NOT NULL DEFAULT 0
        COMMENT '是否置顶' AFTER `from_user_id`;
