package com.niit.feed.mapper;

import com.niit.feed.model.User;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import java.time.LocalDateTime;
import java.util.List;

@Mapper
public interface UserMapper {

    @Select("SELECT * FROM `user` ORDER BY id")
    List<User> findAll();

    @Select("SELECT * FROM `user` WHERE id = #{id}")
    User findById(Long id);

    @Update("UPDATE `user` SET follower_count = follower_count + #{delta} WHERE id = #{userId}")
    void updateFollowerCount(@Param("userId") Long userId, @Param("delta") int delta);

    @Update("UPDATE `user` SET last_active_at = NOW() WHERE id = #{userId}")
    void updateLastActive(@Param("userId") Long userId);

    @Select("SELECT id FROM `user` WHERE last_active_at >= #{since}")
    List<Long> findActiveUserIds(@Param("since") LocalDateTime since);

    @Update("UPDATE `user` SET is_big_v = 1 WHERE id = #{userId}")
    void promoteToBigV(@Param("userId") Long userId);
}
