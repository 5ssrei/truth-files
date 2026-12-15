package com.truthfiles.policedb;

import com.truthfiles.repository.TrafficStatsRepository;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.TreeMap;
import javax.sql.DataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * 警政資料庫的統計引擎：把 open_traffic_accidents 的「統計欄位」載入記憶體（字典編碼，約 9 MB），
 * 在記憶體中篩選與分組。40 萬筆的任意條件查詢約數毫秒，不受 MySQL 快取大小影響。
 *
 * <p>只載入統計維度與死傷人數；地點文字、鄉鎮市區、經緯度、精確時間、事故編號都不載入，
 * 所以這裡不可能回傳單一事故的位置。資料版本（匯入批次）改變時自動重新載入。
 */
@Component
public class TrafficSnapshot {

    private static final Logger log = LoggerFactory.getLogger(TrafficSnapshot.class);

    private static final Dimension[] TEXT_DIMS = {Dimension.ACCIDENT_CLASS, Dimension.COUNTY, Dimension.WEATHER,
            Dimension.ROAD_TYPE, Dimension.ACCIDENT_TYPE, Dimension.PRIMARY_CAUSE};

    /** 查詢結果（未遮蔽，僅後端使用）。base＝同年度（或全部）事故數，用來算比例。 */
    public record Result(CellCounts total, List<GroupCount> groups, long base) {}

    private record Data(String version, int size, short[] year, byte[] month, byte[] hour,
                        Map<Dimension, short[]> codes, Map<Dimension, List<String>> dicts,
                        short[] deaths, short[] injuries) {}

    private final JdbcTemplate streaming;
    private final TrafficStatsRepository statsRepo;
    private volatile Data data;

    public TrafficSnapshot(DataSource dataSource, TrafficStatsRepository statsRepo) {
        this.streaming = new JdbcTemplate(dataSource);
        this.streaming.setFetchSize(Integer.MIN_VALUE); // MySQL Connector/J：逐列串流，不一次載入全部
        this.statsRepo = statsRepo;
    }

    /** 測試重建資料庫後呼叫，下次查詢會重新載入。 */
    public void invalidate() {
        data = null;
    }

    /** 各維度可選的值（文字類依件數由多到少）。 */
    public Map<Dimension, List<String>> options() {
        Data d = current();
        Map<Dimension, List<String>> out = new EnumMap<>(Dimension.class);
        for (Dimension dim : TEXT_DIMS) {
            short[] codes = d.codes().get(dim);
            List<String> dict = d.dicts().get(dim);
            long[] counts = new long[dict.size() + 1];
            for (int i = 0; i < d.size(); i++) counts[codes[i]]++;
            List<Integer> order = new ArrayList<>();
            for (int c = 1; c <= dict.size(); c++) order.add(c);
            order.sort(Comparator.comparingLong((Integer c) -> counts[c]).reversed());
            out.put(dim, order.stream().map(c -> dict.get(c - 1)).toList());
        }
        TreeMap<Integer, Boolean> years = new TreeMap<>();
        for (int i = 0; i < d.size(); i++) years.put((int) d.year()[i], true);
        out.put(Dimension.YEAR, years.keySet().stream().map(String::valueOf).toList());
        return out;
    }

    /** 文字條件不在資料裡時回傳錯誤訊息（白名單）。 */
    public List<String> validate(PoliceDbFilter f) {
        List<String> errors = new ArrayList<>(f.rangeErrors());
        Data d = current();
        check(d, Dimension.ACCIDENT_CLASS, f.accidentClass(), errors);
        check(d, Dimension.COUNTY, f.county(), errors);
        check(d, Dimension.WEATHER, f.weather(), errors);
        check(d, Dimension.ROAD_TYPE, f.roadType(), errors);
        check(d, Dimension.ACCIDENT_TYPE, f.accidentType(), errors);
        check(d, Dimension.PRIMARY_CAUSE, f.primaryCause(), errors);
        return errors;
    }

    private static void check(Data d, Dimension dim, String value, List<String> errors) {
        if (value != null && !d.dicts().get(dim).contains(value)) errors.add(dim.label() + "沒有「" + value + "」這個選項");
    }

    public Result query(PoliceDbFilter f, Dimension groupBy) {
        Data d = current();
        int[] want = new int[TEXT_DIMS.length];
        for (int k = 0; k < TEXT_DIMS.length; k++) {
            String v = value(f, TEXT_DIMS[k]);
            want[k] = v == null ? -1 : d.dicts().get(TEXT_DIMS[k]).indexOf(v) + 1; // 0 表示查無此值
        }
        int hMin = f.hourMin();
        int hMax = f.hourMax();
        Integer year = f.year();
        Integer month = f.month();

        long acc = 0, deaths = 0, injuries = 0, base = 0;
        int groupSize = groupBy == null ? 0 : groupSize(d, groupBy);
        long[][] g = groupBy == null ? null : new long[3][groupSize];
        short[][] textCodes = new short[TEXT_DIMS.length][];
        for (int k = 0; k < TEXT_DIMS.length; k++) textCodes[k] = d.codes().get(TEXT_DIMS[k]);
        short[] groupCodes = groupBy != null && groupBy.textual() ? d.codes().get(groupBy) : null;
        int yMin = groupBy == Dimension.YEAR ? minYear(d) : 0;

        rows:
        for (int i = 0; i < d.size(); i++) {
            if (year != null && d.year()[i] != year) continue;
            base++;
            if (month != null && d.month()[i] != month) continue;
            int h = d.hour()[i];
            if (h < hMin || h > hMax) continue;
            for (int k = 0; k < TEXT_DIMS.length; k++) {
                if (want[k] >= 0 && textCodes[k][i] != want[k]) continue rows;
            }
            acc++;
            deaths += d.deaths()[i];
            injuries += d.injuries()[i];
            if (g != null) {
                int slot = switch (groupBy) {
                    case YEAR -> d.year()[i] - yMin;
                    case MONTH -> d.month()[i];
                    case HOUR -> h;
                    default -> groupCodes[i];
                };
                g[0][slot]++;
                g[1][slot] += d.deaths()[i];
                g[2][slot] += d.injuries()[i];
            }
        }
        List<GroupCount> groups = g == null ? List.of() : groups(d, groupBy, g, yMin);
        return new Result(new CellCounts(acc, deaths, injuries), groups, base);
    }

    private static List<GroupCount> groups(Data d, Dimension by, long[][] g, int yMin) {
        List<GroupCount> out = new ArrayList<>();
        for (int slot = 0; slot < g[0].length; slot++) {
            if (g[0][slot] == 0) continue;
            String label = switch (by) {
                case YEAR -> String.valueOf(slot + yMin);
                case MONTH, HOUR -> String.valueOf(slot);
                default -> slot == 0 ? Dimension.MISSING : d.dicts().get(by).get(slot - 1);
            };
            out.add(new GroupCount(label, g[0][slot], g[1][slot], g[2][slot]));
        }
        if (by.textual()) out.sort(Comparator.comparingLong(GroupCount::accidents).reversed());
        return out;
    }

    private static int groupSize(Data d, Dimension by) {
        return switch (by) {
            case YEAR -> maxYear(d) - minYear(d) + 1;
            case MONTH -> 13;
            case HOUR -> 24;
            default -> d.dicts().get(by).size() + 1;
        };
    }

    private static int minYear(Data d) {
        int m = Integer.MAX_VALUE;
        for (int i = 0; i < d.size(); i++) m = Math.min(m, d.year()[i]);
        return m == Integer.MAX_VALUE ? 0 : m;
    }

    private static int maxYear(Data d) {
        int m = 0;
        for (int i = 0; i < d.size(); i++) m = Math.max(m, d.year()[i]);
        return m;
    }

    static String value(PoliceDbFilter f, Dimension dim) {
        return switch (dim) {
            case ACCIDENT_CLASS -> f.accidentClass();
            case COUNTY -> f.county();
            case WEATHER -> f.weather();
            case ROAD_TYPE -> f.roadType();
            case ACCIDENT_TYPE -> f.accidentType();
            case PRIMARY_CAUSE -> f.primaryCause();
            default -> throw new IllegalArgumentException(dim.name());
        };
    }

    // ------------------------------------------------------------------ 載入

    private Data current() {
        String version = statsRepo.dataVersion() + ":" + statsRepo.maxAccidentId();
        Data d = data;
        if (d != null && Objects.equals(d.version(), version)) return d;
        synchronized (this) {
            d = data;
            if (d != null && Objects.equals(d.version(), version)) return d;
            data = d = load(version);
            return d;
        }
    }

    private Data load(String version) {
        long t0 = System.nanoTime();
        int cap = 1024;
        short[][] arr = new short[3][cap]; // year, deaths, injuries
        byte[][] small = new byte[2][cap]; // month, hour
        Map<Dimension, short[]> codes = new EnumMap<>(Dimension.class);
        Map<Dimension, Map<String, Short>> dictIndex = new EnumMap<>(Dimension.class);
        Map<Dimension, List<String>> dicts = new EnumMap<>(Dimension.class);
        for (Dimension dim : TEXT_DIMS) {
            codes.put(dim, new short[cap]);
            dictIndex.put(dim, new HashMap<>());
            dicts.put(dim, new ArrayList<>());
        }
        int[] n = {0};
        short[][][] holder = {arr};
        byte[][][] smallHolder = {small};
        streaming.query("""
                SELECT occurred_year, MONTH(occurred_at) AS m, occurred_hour, death_count, injury_count,
                       accident_class, county, weather, road_type, accident_type, primary_cause
                FROM open_traffic_accidents
                """, rs -> {
            int i = n[0];
            if (i == holder[0][0].length) {
                int newCap = i * 2;
                for (int k = 0; k < 3; k++) holder[0][k] = java.util.Arrays.copyOf(holder[0][k], newCap);
                for (int k = 0; k < 2; k++) smallHolder[0][k] = java.util.Arrays.copyOf(smallHolder[0][k], newCap);
                for (Dimension dim : TEXT_DIMS) codes.put(dim, java.util.Arrays.copyOf(codes.get(dim), newCap));
            }
            holder[0][0][i] = rs.getShort(1);
            smallHolder[0][0][i] = rs.getByte(2);
            smallHolder[0][1][i] = rs.getByte(3);
            holder[0][1][i] = rs.getShort(4);
            holder[0][2][i] = rs.getShort(5);
            for (int k = 0; k < TEXT_DIMS.length; k++) {
                Dimension dim = TEXT_DIMS[k];
                String v = rs.getString(6 + k);
                short code = 0;
                if (v != null) {
                    Map<String, Short> idx = dictIndex.get(dim);
                    Short c = idx.get(v);
                    if (c == null) {
                        dicts.get(dim).add(v);
                        c = (short) dicts.get(dim).size();
                        if (c < 0) throw new IllegalStateException(dim + " 的類別過多");
                        idx.put(v, c);
                    }
                    code = c;
                }
                codes.get(dim)[i] = code;
            }
            n[0] = i + 1;
        });
        int size = n[0];
        Map<Dimension, List<String>> frozenDicts = new LinkedHashMap<>();
        dicts.forEach((k, v) -> frozenDicts.put(k, List.copyOf(v)));
        Data d = new Data(version, size, holder[0][0], smallHolder[0][0], smallHolder[0][1], codes, frozenDicts,
                holder[0][1], holder[0][2]);
        log.info("警政資料庫載入完成：{} 筆，{} ms（資料版本 {}）", size, (System.nanoTime() - t0) / 1_000_000, version);
        return d;
    }
}
