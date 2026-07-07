CREATE TABLE IF NOT EXISTS `user` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(100) NOT NULL,
    `avatar` VARCHAR(500) DEFAULT '',
    `is_big_v` TINYINT(1) NOT NULL DEFAULT 0,
    `follower_count` INT NOT NULL DEFAULT 0,
    `last_active_at` DATETIME DEFAULT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `feed_post` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `content` TEXT NOT NULL,
    `like_count` INT NOT NULL DEFAULT 0,
    `comment_count` INT NOT NULL DEFAULT 0,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `feed_inbox` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `post_id` BIGINT NOT NULL,
    `from_user_id` BIGINT NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_user_id_created` (`user_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `feed_outbox` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `post_id` BIGINT NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_user_id` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `follow_relation` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `target_user_id` BIGINT NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_user_target` (`user_id`, `target_user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `block_relation` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `target_user_id` BIGINT NOT NULL,
    `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_user_target` (`user_id`, `target_user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO `user` (`id`, `name`, `avatar`, `is_big_v`, `follower_count`) VALUES
(1, '我', '', 0, 86),
(2, '老妈', '', 0, 23),
(3, '老王', '', 0, 152),
(4, '陈大佬', '', 0, 2300),
(5, '小美', '', 0, 67),
(6, '雷军', '', 1, 23500000),
(7, '余承东', '', 1, 18600000),
(8, '刘强东', '', 1, 15200000),
(9, '罗永浩', '', 1, 9800000),
(10, '导师', '', 0, 340);

INSERT INTO `feed_post` (`id`, `user_id`, `content`, `created_at`) VALUES
(1, 3, '凌晨三点终于把推模式的批量写入调通了，INSERT一次插500条，从3秒降到30毫秒，爽！', '2026-07-01 09:30:00'),
(2, 6, '小米汽车 SU7 Ultra 纽北成绩 6分46秒，中国品牌第一次登顶！', '2026-07-01 09:15:00'),
(3, 2, '儿子今天实训第一天，说要做微信朋友圈，晚上回家给我演示', '2026-07-01 08:50:00'),
(4, 7, '华为鸿蒙生态设备突破12亿台，感谢每一位开发者的支持！', '2026-07-01 08:30:00'),
(5, 5, '有人知道 MySQL 主从延迟怎么解决吗？配了一上午还是同步不上', '2026-07-01 08:15:00'),
(6, 8, '京东物流无人机在西藏完成首次珠峰大本营配送，海拔5200米！', '2026-07-01 07:45:00'),
(7, 4, 'Feed系统架构经验：inbox表一定要建(user_id, created_at)联合索引，否则深翻页直接爆炸', '2026-07-01 07:20:00'),
(8, 9, '交个朋友，今天直播间给大家演示一个 Feed 流系统是怎么从零搭建的', '2026-07-01 06:50:00'),
(9, 10, '实训Day1，希望大家认真学习推拉结合的架构思想，这在工业界是非常经典的设计模式。', '2026-07-01 06:30:00');

INSERT INTO `feed_inbox` (`user_id`, `post_id`, `from_user_id`, `created_at`) VALUES
(1, 1, 3, '2026-07-01 09:30:00'),
(2, 1, 3, '2026-07-01 09:30:00'),
(4, 1, 3, '2026-07-01 09:30:00'),
(5, 1, 3, '2026-07-01 09:30:00'),
(10, 1, 3, '2026-07-01 09:30:00'),
(1, 3, 2, '2026-07-01 08:50:00'),
(1, 5, 5, '2026-07-01 08:15:00'),
(3, 5, 5, '2026-07-01 08:15:00'),
(4, 5, 5, '2026-07-01 08:15:00'),
(1, 7, 4, '2026-07-01 07:20:00'),
(1, 9, 10, '2026-07-01 06:30:00'),
(3, 9, 10, '2026-07-01 06:30:00'),
(4, 9, 10, '2026-07-01 06:30:00'),
(5, 9, 10, '2026-07-01 06:30:00');

INSERT INTO `feed_outbox` (`user_id`, `post_id`, `created_at`) VALUES
(6, 2, '2026-07-01 09:15:00'),
(7, 4, '2026-07-01 08:30:00'),
(8, 6, '2026-07-01 07:45:00'),
(9, 8, '2026-07-01 06:50:00');

INSERT INTO `follow_relation` (`user_id`, `target_user_id`) VALUES
(1, 2), (1, 3), (1, 4), (1, 5), (1, 6), (1, 7), (1, 8), (1, 9), (1, 10);

ALTER TABLE `feed_post` ADD COLUMN `visible_until` DATETIME DEFAULT NULL COMMENT '过期时间' AFTER `comment_count`, ADD KEY `idx_visible_until` (`visible_until`);
ALTER TABLE `feed_inbox` ADD COLUMN `is_pinned` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否置顶' AFTER `from_user_id`;

