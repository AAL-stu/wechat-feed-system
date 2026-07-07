package com.niit.feed.config;

import org.springframework.jdbc.datasource.lookup.AbstractRoutingDataSource;

import java.util.concurrent.ConcurrentHashMap;

public class RoutingDataSource extends AbstractRoutingDataSource {

    private static final ThreadLocal<String> CONTEXT = new ThreadLocal<>();
    private static final long MASTER_WINDOW_MS = 5000;
    private static final ConcurrentHashMap<Long, Long> LAST_POST_TIME = new ConcurrentHashMap<>();

    public static void setMaster() { CONTEXT.set("master"); }
    public static void setSlave() { CONTEXT.set("slave"); }
    public static void clear() { CONTEXT.remove(); }

    public static String getCurrent() { return CONTEXT.get(); }

    public static void recordPostTime(Long userId) {
        LAST_POST_TIME.put(userId, System.currentTimeMillis());
    }

    public static boolean shouldReadMaster(Long userId) {
        Long lastPost = LAST_POST_TIME.get(userId);
        if (lastPost == null) return false;
        return System.currentTimeMillis() - lastPost < MASTER_WINDOW_MS;
    }

    @Override
    protected Object determineCurrentLookupKey() {
        return CONTEXT.get() != null ? CONTEXT.get() : "master";
    }
}
