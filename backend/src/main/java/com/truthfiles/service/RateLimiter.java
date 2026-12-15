package com.truthfiles.service;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

/** 每位玩家一分鐘內的查詢次數上限（滑動視窗，存在記憶體；單一後端實例用）。 */
@Component
public class RateLimiter {

    private static final long WINDOW_MS = 60_000;

    private final Map<Long, Deque<Long>> hits = new ConcurrentHashMap<>();

    /** 清除所有紀錄（整合測試重建資料庫、使用者編號重新從 1 開始時使用）。 */
    public void reset() {
        hits.clear();
    }

    /** 未超過上限時記錄一次並回傳 true。 */
    public boolean tryAcquire(Long userId, int limitPerMinute) {
        long now = System.currentTimeMillis();
        Deque<Long> q = hits.computeIfAbsent(userId, k -> new ArrayDeque<>());
        synchronized (q) {
            while (!q.isEmpty() && now - q.peekFirst() >= WINDOW_MS) q.pollFirst();
            if (q.size() >= limitPerMinute) return false;
            q.addLast(now);
            return true;
        }
    }
}
