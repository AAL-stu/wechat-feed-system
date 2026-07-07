package com.niit.feed.service;

import com.niit.feed.config.RoutingDataSource;
import com.niit.feed.mapper.BlockRelationMapper;
import com.niit.feed.mapper.FeedInboxMapper;
import com.niit.feed.mapper.FeedOutboxMapper;
import com.niit.feed.mapper.FeedPostMapper;
import com.niit.feed.mapper.FollowRelationMapper;
import com.niit.feed.mapper.UserMapper;
import com.niit.feed.model.FeedInbox;
import com.niit.feed.model.FeedOutbox;
import com.niit.feed.model.FeedPost;
import com.niit.feed.model.User;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class FeedService {

    private static final Logger log = LoggerFactory.getLogger(FeedService.class);

    private final FeedPostMapper postMapper;
    private final FeedInboxMapper inboxMapper;
    private final FeedOutboxMapper outboxMapper;
    private final FollowRelationMapper followMapper;
    private final UserMapper userMapper;
    private final UserService userService;
    private final BlockRelationMapper blockMapper;

    public FeedService(FeedPostMapper postMapper,
                       FeedInboxMapper inboxMapper,
                       FeedOutboxMapper outboxMapper,
                       FollowRelationMapper followMapper,
                       UserMapper userMapper,
                       UserService userService,
                       BlockRelationMapper blockMapper) {
        this.postMapper = postMapper;
        this.inboxMapper = inboxMapper;
        this.outboxMapper = outboxMapper;
        this.followMapper = followMapper;
        this.userMapper = userMapper;
        this.userService = userService;
        this.blockMapper = blockMapper;
    }

    /**
     * 发帖：
     * - 大V：只写 outbox（拉模式）
     * - 普通用户：分层推送 —— 只推给 24h 内活跃的粉丝（推模式）
     */
    @Transactional
    public FeedPost createPost(Long userId, String content) {
        RoutingDataSource.setMaster();

        FeedPost post = new FeedPost();
        post.setUserId(userId);
        post.setContent(content);
        post.setVisibleUntil(LocalDateTime.now().plusHours(72));
        postMapper.insert(post);
        log.info("发帖成功: postId={}, userId={}", post.getId(), userId);

        User user = userMapper.findById(userId);
        boolean isBigV = user != null && user.getIsBigV();

        if (isBigV) {
            // 大V分支（拉模式）：只写 outbox
            FeedOutbox outbox = new FeedOutbox();
            outbox.setUserId(userId);
            outbox.setPostId(post.getId());
            outboxMapper.insert(outbox);
            post.setSource("pull");
            log.info("大V发帖（拉模式）: postId={}, 只写1条 outbox", post.getId());
        } else {
            // 分层推送：只推给 24h 内活跃的粉丝
            LocalDateTime since = LocalDateTime.now().minus(Duration.ofHours(24));
            List<Long> activeFollowerIds = userMapper.findActiveUserIds(since);

            // 从活跃粉丝中筛选出关注了当前用户的
            List<Long> allFollowerIds = followMapper.findFollowerIds(userId);
            List<Long> targetIds = new ArrayList<>();
            for (Long fid : allFollowerIds) {
                if (activeFollowerIds.contains(fid)) {
                    targetIds.add(fid);
                }
            }
            targetIds.add(userId); // 自己也能看到

            List<FeedInbox> inboxList = new ArrayList<>();
            for (Long targetId : targetIds) {
                FeedInbox inbox = new FeedInbox();
                inbox.setUserId(targetId);
                inbox.setPostId(post.getId());
                inbox.setFromUserId(userId);
                inboxList.add(inbox);
            }
            if (!inboxList.isEmpty()) {
                inboxMapper.batchInsert(inboxList);
            }
            post.setSource("push");
            log.info("写扩散完成: 推给 {} 个活跃粉丝 (总粉丝 {} 个)", inboxList.size() - 1, allFollowerIds.size());
        }

        post.setUserName(user != null ? user.getName() : "未知");

        RoutingDataSource.recordPostTime(userId);
        return post;
    }

    /**
     * 读收件箱（推模式）
     */
    public Map<String, Object> getInbox(Long userId, Long cursor, int size) {
        List<FeedInbox> list = inboxMapper.findByUserId(userId, cursor, size + 1);
        boolean hasMore = list.size() > size;
        if (hasMore) {
            list = list.subList(0, size);
        }
        Long nextCursor = hasMore ? list.get(list.size() - 1).getId() : null;

        Map<String, Object> result = new HashMap<>();
        result.put("list", list);
        result.put("hasMore", hasMore);
        result.put("nextCursor", nextCursor);
        return result;
    }

    /**
     * 读发件箱（拉模式）
     */
    public Map<String, Object> getOutbox(Long userId, Long cursor, int size) {
        List<FeedOutbox> list = outboxMapper.findByUserId(userId, cursor, size + 1);
        boolean hasMore = list.size() > size;
        if (hasMore) {
            list = list.subList(0, size);
        }
        Long nextCursor = hasMore ? list.get(list.size() - 1).getId() : null;

        Map<String, Object> result = new HashMap<>();
        result.put("list", list);
        result.put("hasMore", hasMore);
        result.put("nextCursor", nextCursor);
        return result;
    }

    /**
     * 推拉结合 Timeline：
     * 1. 读自己的 inbox（普通用户帖子）
     * 2. 读关注的大V的 outbox
     * 3. 按时间合并排序
     * 4. 游标分页
     */
    public Map<String, Object> getTimeline(Long userId, Long cursor, int size) {
        if (RoutingDataSource.shouldReadMaster(userId)) {
            RoutingDataSource.setMaster();
        } else {
            RoutingDataSource.setMaster(); // slave not ready, fallback to master
        }

        // 先读 inbox（包含普通用户推送的帖子）
        List<FeedInbox> inboxList = inboxMapper.findByUserId(userId, null, size * 2);

        // 读关注的大V的 outbox
        List<Long> bigVIds = followMapper.findFollowedBigVIds(userId);
        List<FeedOutbox> outboxList = new ArrayList<>();
        for (Long bigVId : bigVIds) {
            List<FeedOutbox> posts = outboxMapper.findByUserId(bigVId, null, size);
            outboxList.addAll(posts);
        }

        // 合并排序：将 inbox 和 outbox 统一为 FeedPost 视图
        List<FeedPost> merged = new ArrayList<>();

        for (FeedInbox item : inboxList) {
            FeedPost p = new FeedPost();
            p.setId(item.getPostId());
            p.setUserId(item.getFromUserId());
            p.setContent(item.getContent());
            p.setUserName(item.getFromUserName());
            p.setSource("push");
            p.setIsPinned(item.getIsPinned());
            p.setCreatedAt(item.getCreatedAt());
            merged.add(p);
        }

        for (FeedOutbox item : outboxList) {
            FeedPost p = new FeedPost();
            p.setId(item.getPostId());
            p.setUserId(item.getUserId());
            p.setContent(item.getContent());
            p.setUserName(item.getUserName());
            p.setSource("pull");
            p.setIsPinned(false);
            p.setCreatedAt(item.getCreatedAt());
            merged.add(p);
        }

        // 屏蔽过滤：去掉被屏蔽用户的帖子
        List<Long> blockedIds = blockMapper.findBlockedUserIds(userId);
        if (blockedIds != null && !blockedIds.isEmpty()) {
            Set<Long> blockedSet = new HashSet<>(blockedIds);
            merged.removeIf(p -> blockedSet.contains(p.getUserId()));
        }

        // 置顶优先，然后按时间降序排序
        merged.sort((a, b) -> {
            boolean pinnedA = Boolean.TRUE.equals(a.getIsPinned());
            boolean pinnedB = Boolean.TRUE.equals(b.getIsPinned());
            if (pinnedA != pinnedB) return pinnedA ? -1 : 1;
            return b.getCreatedAt().compareTo(a.getCreatedAt());
        });

        // 去重（同一个 postId 只保留一条）
        List<FeedPost> deduped = new ArrayList<>();
        java.util.Set<Long> seen = new java.util.HashSet<>();
        for (FeedPost p : merged) {
            if (seen.add(p.getId())) {
                deduped.add(p);
            }
        }

        // 游标分页
        int fromIndex = 0;
        if (cursor != null) {
            for (int i = 0; i < deduped.size(); i++) {
                if (deduped.get(i).getId() < cursor) {
                    fromIndex = i + 1;
                }
            }
        }
        int toIndex = Math.min(fromIndex + size + 1, deduped.size());
        List<FeedPost> page = deduped.subList(fromIndex, toIndex);

        boolean hasMore = page.size() > size;
        if (hasMore) {
            page = new ArrayList<>(page.subList(0, size));
        }
        Long nextCursor = hasMore && !page.isEmpty() ? page.get(page.size() - 1).getId() : null;

        Map<String, Object> result = new HashMap<>();
        result.put("list", page);
        result.put("hasMore", hasMore);
        result.put("nextCursor", nextCursor);
        return result;
    }

    /**
     * 大V阈值
     */
    public int getBigVThreshold() {
        return 1000;
    }

    /**
     * 晋升大V：设为 is_big_v=1，并将历史帖子迁移到 outbox
     */
    @Transactional
    public void promoteToBigV(Long userId) {
        RoutingDataSource.setMaster();

        User user = userMapper.findById(userId);
        if (user == null || user.getIsBigV()) {
            log.info("用户 {} 已是大V或不存在，跳过晋升", userId);
            return;
        }

        // 升级标记
        userMapper.promoteToBigV(userId);
        log.info("用户 {} 晋升为大V", userId);

        // 迁移历史帖子到 outbox
        List<FeedPost> historyPosts = postMapper.findByUserId(userId);
        for (FeedPost post : historyPosts) {
            FeedOutbox outbox = new FeedOutbox();
            outbox.setUserId(userId);
            outbox.setPostId(post.getId());
            outboxMapper.insert(outbox);
        }
        log.info("迁移 {} 条历史帖子到 outbox", historyPosts.size());
    }

    /**
     * 写扩散统计（调试面板用）
     */
    public Map<String, Object> getFanoutStats(Long userId) {
        RoutingDataSource.setMaster(); // slave not ready, fallback to master

        User user = userMapper.findById(userId);
        boolean isBigV = user != null && user.getIsBigV();
        int followerCount = user != null ? user.getFollowerCount() : 0;

        Map<String, Object> stats = new HashMap<>();
        stats.put("lastPostFanoutCount", isBigV ? 1 : followerCount);
        stats.put("mode", isBigV ? "pull" : "push");
        stats.put("isBigV", isBigV);
        return stats;
    }

    /**
     * 置顶/取消置顶
     */
    public void pinPost(Long userId, Long postId, boolean pinned) {
        if (pinned) {
            inboxMapper.pinPost(userId, postId);
        } else {
            inboxMapper.unpinPost(userId, postId);
        }
        log.info("置顶操作: userId={}, postId={}, pinned={}", userId, postId, pinned);
    }

    /**
     * 定时清理过期帖子（每1小时）
     */
    @Scheduled(fixedRate = 3600000)
    public void cleanExpiredPosts() {
        RoutingDataSource.setMaster();
        int deleted = inboxMapper.deleteExpiredInbox();
        if (deleted > 0) {
            log.info("定时清理: 清除了{}条过期帖子的inbox记录", deleted);
        }
    }
}
