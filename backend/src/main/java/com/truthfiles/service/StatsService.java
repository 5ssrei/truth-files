package com.truthfiles.service;

import com.truthfiles.dto.TrafficStatsDto;
import com.truthfiles.repository.TrafficStatsRepository;
import java.time.LocalDateTime;
import java.util.Objects;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 交通事故統計。資料只在匯入時改變，所以結果快取在記憶體；
 * 每次請求只查 data_import_batches 的版本（極小的表），版本變了才重算 5 個統計查詢。
 */
@Service
@Transactional(readOnly = true)
public class StatsService {

    private static final Logger log = LoggerFactory.getLogger(StatsService.class);

    private record Cached(String version, TrafficStatsDto stats) {}

    private final TrafficStatsRepository repo;
    private volatile Cached cache;

    public StatsService(TrafficStatsRepository repo) {
        this.repo = repo;
    }

    public TrafficStatsDto traffic() {
        String version = repo.dataVersion();
        Cached c = cache;
        if (c != null && Objects.equals(c.version(), version)) return c.stats();
        synchronized (this) {
            c = cache;
            if (c != null && Objects.equals(c.version(), version)) return c.stats();
            long t0 = System.nanoTime();
            var t = repo.totals();
            TrafficStatsDto stats = new TrafficStatsDto(t.totalRows(), t.earliest(), t.latest(), repo.byYear(),
                    repo.byCounty(), repo.byHour(), repo.topCauses(10), repo.sources(), LocalDateTime.now());
            cache = new Cached(version, stats);
            log.info("交通統計重算：{} 筆，{} ms（資料版本 {}）", t.totalRows(), (System.nanoTime() - t0) / 1_000_000, version);
            return stats;
        }
    }
}
