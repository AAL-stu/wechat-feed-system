package com.niit.feed.controller;

import com.niit.feed.config.RoutingDataSource;
import com.niit.feed.service.FeedService;
import com.niit.feed.service.UserService;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/debug")
public class DebugController {

    private final FeedService feedService;
    private final UserService userService;

    public DebugController(FeedService feedService, UserService userService) {
        this.feedService = feedService;
        this.userService = userService;
    }

    @GetMapping("/fanout-stats")
    public Map<String, Object> fanoutStats() {
        Long userId = userService.getCurrentUserId();
        return feedService.getFanoutStats(userId);
    }

    @GetMapping("/feed-source")
    public Map<String, Object> feedSource() {
        Long userId = userService.getCurrentUserId();
        Map<String, Object> timeline = feedService.getTimeline(userId, null, 50);

        @SuppressWarnings("unchecked")
        List<Map<String, Object>> list = (List<Map<String, Object>>) timeline.get("list");

        long pushCount = list.stream().filter(item -> "push".equals(item.get("source"))).count();
        long pullCount = list.stream().filter(item -> "pull".equals(item.get("source"))).count();
        long catchupCount = list.stream().filter(item -> "catchup".equals(item.get("source"))).count();

        Map<String, Object> result = new HashMap<>();
        result.put("total", list.size());
        result.put("pushCount", pushCount);
        result.put("pullCount", pullCount);
        result.put("catchupCount", catchupCount);
        result.put("pushRatio", list.isEmpty() ? 0 : (double) pushCount / list.size());
        result.put("pullRatio", list.isEmpty() ? 0 : (double) pullCount / list.size());
        return result;
    }

    @GetMapping("/db-route")
    public Map<String, Object> dbRoute() {
        Long userId = userService.getCurrentUserId();
        Map<String, Object> result = new HashMap<>();
        result.put("currentSource", RoutingDataSource.getCurrent());
        result.put("forceMasterActive", RoutingDataSource.shouldReadMaster(userId));
        result.put("masterWindowMs", 5000);
        return result;
    }

    @GetMapping("/promotion-check")
    public Map<String, Object> promotionCheck(@RequestParam Long userId) {
        return feedService.getFanoutStats(userId);
    }
}
