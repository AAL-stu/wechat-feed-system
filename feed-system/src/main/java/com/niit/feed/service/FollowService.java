package com.niit.feed.service;

import com.niit.feed.mapper.FollowRelationMapper;
import com.niit.feed.mapper.UserMapper;
import com.niit.feed.model.FollowRelation;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class FollowService {

    private final FollowRelationMapper followMapper;
    private final UserMapper userMapper;
    private final UserService userService;

    public FollowService(FollowRelationMapper followMapper,
                          UserMapper userMapper,
                          UserService userService) {
        this.followMapper = followMapper;
        this.userMapper = userMapper;
        this.userService = userService;
    }

    @Transactional
    public void follow(Long userId, Long targetUserId) {
        FollowRelation relation = new FollowRelation();
        relation.setUserId(userId);
        relation.setTargetUserId(targetUserId);
        followMapper.insert(relation);
        userMapper.updateFollowerCount(targetUserId, 1);
    }

    @Transactional
    public void unfollow(Long userId, Long targetUserId) {
        FollowRelation relation = new FollowRelation();
        relation.setUserId(userId);
        relation.setTargetUserId(targetUserId);
        followMapper.delete(relation);
        userMapper.updateFollowerCount(targetUserId, -1);
    }

    public List<FollowRelation> getFollowingList(Long userId) {
        return followMapper.findByUserId(userId);
    }
}
