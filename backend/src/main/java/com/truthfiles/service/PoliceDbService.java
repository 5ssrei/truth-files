package com.truthfiles.service;

import com.truthfiles.config.PoliceDbProperties;
import com.truthfiles.dto.PoliceDbOptionsDto;
import com.truthfiles.dto.PoliceDbQueryRequest;
import com.truthfiles.dto.PoliceDbResultDto;
import com.truthfiles.dto.TrafficStatsDto;
import com.truthfiles.entity.ActionType;
import com.truthfiles.entity.InvestigationLog;
import com.truthfiles.exception.ApiException;
import com.truthfiles.policedb.Dimension;
import com.truthfiles.policedb.GroupCount;
import com.truthfiles.policedb.PoliceDbFilter;
import com.truthfiles.policedb.TrafficSnapshot;
import com.truthfiles.repository.InvestigationLogRepository;
import com.truthfiles.repository.TrafficStatsRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

/**
 * 遊戲內的「警政資料庫」：對 40 萬筆公開資料做條件統計。
 * 只回傳彙總數字；少於 minCell 件的格子不給確切數字；每個回應都附資料來源與顯名聲明。
 */
@Service
public class PoliceDbService {

    private final TrafficSnapshot snapshot;
    private final TrafficStatsRepository statsRepo;
    private final ProgressService progressService;
    private final InvestigationLogRepository logRepo;
    private final RateLimiter rateLimiter;
    private final PoliceDbProperties props;

    public PoliceDbService(TrafficSnapshot snapshot, TrafficStatsRepository statsRepo, ProgressService progressService,
                           InvestigationLogRepository logRepo, RateLimiter rateLimiter, PoliceDbProperties props) {
        this.snapshot = snapshot;
        this.statsRepo = statsRepo;
        this.progressService = progressService;
        this.logRepo = logRepo;
        this.rateLimiter = rateLimiter;
        this.props = props;
    }

    /** 啟動後在背景先載入，第一位玩家不用等。 */
    @EventListener(ApplicationReadyEvent.class)
    public void warmUp() {
        if (!props.warmUp()) return;
        Thread t = new Thread(() -> {
            try {
                snapshot.options();
            } catch (RuntimeException e) {
                org.slf4j.LoggerFactory.getLogger(PoliceDbService.class).warn("警政資料庫預先載入失敗：{}", e.toString());
            }
        }, "police-db-warmup");
        t.setDaemon(true);
        t.start();
    }

    public PoliceDbOptionsDto options() {
        Map<Dimension, List<String>> o = snapshot.options();
        return new PoliceDbOptionsDto(o.get(Dimension.YEAR).stream().map(Integer::valueOf).toList(),
                o.get(Dimension.ACCIDENT_CLASS).stream().sorted().toList(), o.get(Dimension.COUNTY),
                o.get(Dimension.WEATHER), o.get(Dimension.ROAD_TYPE), o.get(Dimension.ACCIDENT_TYPE),
                o.get(Dimension.PRIMARY_CAUSE),
                Arrays.stream(Dimension.values()).map(d -> new PoliceDbOptionsDto.GroupByOption(d.name(), d.label())).toList(),
                props.minCell(), sources());
    }

    public PoliceDbResultDto query(Long userId, PoliceDbQueryRequest req) {
        if (!rateLimiter.tryAcquire(userId, props.maxQueriesPerMinute())) {
            throw new ApiException(HttpStatus.TOO_MANY_REQUESTS, "查詢太頻繁了，請稍候一分鐘再查");
        }
        PoliceDbFilter f = req.filter() == null ? PoliceDbFilter.ALL : req.filter();
        List<String> errors = snapshot.validate(f);
        if (!errors.isEmpty()) throw ApiException.badRequest(String.join("；", errors));
        if (req.progressId() != null) {
            var p = progressService.owned(userId, req.progressId(), false);
            logRepo.save(new InvestigationLog(p.getId(), ActionType.POLICE_DB_QUERY, null, null,
                    clip(f.describe() + (req.groupBy() == null ? "" : "／依" + req.groupBy().label() + "分組"))));
        }

        TrafficSnapshot.Result r = snapshot.query(f, req.groupBy());
        int min = props.minCell();
        long n = r.total().accidents();
        boolean hide = hidden(n, min);
        String shareBase = f.year() == null ? "占全部事故" : "占 " + f.year() + " 年全部事故";

        List<GroupCount> all = r.groups();
        List<PoliceDbResultDto.Group> groups = all.stream().limit(props.maxGroups()).map(g -> {
            boolean h = hidden(g.accidents(), min);
            return new PoliceDbResultDto.Group(g.label(), h ? null : g.accidents(), h ? null : g.deaths(),
                    h ? null : g.injuries(), h, h ? null : percent(g.accidents(), n));
        }).toList();
        return new PoliceDbResultDto(f.describe(), hide ? null : n, hide ? null : r.total().deaths(),
                hide ? null : r.total().injuries(), hide, hide ? null : percent(n, r.base()), shareBase,
                req.groupBy(), req.groupBy() == null ? null : req.groupBy().label(), groups, all.size(),
                all.size() > groups.size(), min, sources());
    }

    List<TrafficStatsDto.Source> sources() {
        return statsRepo.sources();
    }

    static boolean hidden(long n, int minCell) {
        return n > 0 && n < minCell;
    }

    static BigDecimal percent(long part, long whole) {
        if (whole == 0) return null;
        return BigDecimal.valueOf(part * 100).divide(BigDecimal.valueOf(whole), 1, RoundingMode.HALF_UP);
    }

    private static String clip(String s) {
        return s.length() <= 500 ? s : s.substring(0, 500);
    }
}
