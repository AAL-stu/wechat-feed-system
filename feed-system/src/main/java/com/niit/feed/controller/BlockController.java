package com.niit.feed.controller;

import com.niit.feed.mapper.BlockRelationMapper;
import com.niit.feed.model.BlockRelation;
import com.niit.feed.service.UserService;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/block")
public class BlockController {

    private final BlockRelationMapper blockMapper;
    private final UserService userService;

    public BlockController(BlockRelationMapper blockMapper, UserService userService) {
        this.blockMapper = blockMapper;
        this.userService = userService;
    }

    @PostMapping
    public Map<String, Object> block(@RequestBody Map<String, String> body) {
        Long userId = userService.getCurrentUserId();
        Long targetUserId = Long.valueOf(body.get("targetUserId"));
        String action = body.getOrDefault("action", "block");

        BlockRelation relation = new BlockRelation();
        relation.setUserId(userId);
        relation.setTargetUserId(targetUserId);

        if ("unblock".equals(action)) {
            blockMapper.delete(relation);
        } else {
            blockMapper.insert(relation);
        }
        return Map.of("ok", true);
    }
}
