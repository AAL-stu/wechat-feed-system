-- Day4-b: 添加性能索引
ALTER TABLE feed_inbox ADD INDEX idx_user_created (user_id, created_at);
