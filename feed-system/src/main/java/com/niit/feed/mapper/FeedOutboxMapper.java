package com.niit.feed.mapper;

import com.niit.feed.model.FeedOutbox;
import org.apache.ibatis.annotations.*;
import java.util.List;

@Mapper
public interface FeedOutboxMapper {

    @Insert("INSERT INTO feed_outbox (user_id, post_id) VALUES (#{userId}, #{postId})")
    @Options(useGeneratedKeys = true, keyProperty = "id")
    void insert(FeedOutbox outbox);

    List<FeedOutbox> findByUserId(@Param("userId") Long userId,
                                   @Param("cursor") Long cursor,
                                   @Param("size") int size);
}
