package com.truthfiles.policedb;

import java.util.ArrayList;
import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * 直接用 SQL 在 MySQL 上計算統計（查證任務的標準答案用）。
 * 欄位名稱來自 Dimension 白名單，條件值一律用參數綁定。
 */
@Component
public class TrafficSqlEvaluator {

    private final JdbcTemplate jdbc;

    public TrafficSqlEvaluator(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public CellCounts count(PoliceDbFilter f) {
        List<Object> params = new ArrayList<>();
        String where = where(f, params);
        return jdbc.queryForObject("SELECT COUNT(*), COALESCE(SUM(death_count), 0), COALESCE(SUM(injury_count), 0) "
                        + "FROM open_traffic_accidents" + where,
                (rs, i) -> new CellCounts(rs.getLong(1), rs.getLong(2), rs.getLong(3)), params.toArray());
    }

    /** 依維度分組，件數由多到少（NULL 分組標示為「未記載」）。 */
    public List<GroupCount> groupBy(PoliceDbFilter f, Dimension by) {
        List<Object> params = new ArrayList<>();
        String where = where(f, params);
        String expr = by.sqlExpr();
        return jdbc.query("SELECT " + expr + " AS g, COUNT(*) AS n, COALESCE(SUM(death_count), 0), "
                        + "COALESCE(SUM(injury_count), 0) FROM open_traffic_accidents" + where
                        + " GROUP BY " + expr + " ORDER BY n DESC",
                (rs, i) -> new GroupCount(rs.getString(1) == null ? Dimension.MISSING : rs.getString(1),
                        rs.getLong(2), rs.getLong(3), rs.getLong(4)), params.toArray());
    }

    static String where(PoliceDbFilter f, List<Object> params) {
        List<String> c = new ArrayList<>();
        if (f.year() != null) { c.add("occurred_year = ?"); params.add(f.year()); }
        if (f.accidentClass() != null) { c.add("accident_class = ?"); params.add(f.accidentClass()); }
        if (f.county() != null) { c.add("county = ?"); params.add(f.county()); }
        if (f.month() != null) { c.add("MONTH(occurred_at) = ?"); params.add(f.month()); }
        if (f.hasHourRange()) { c.add("occurred_hour BETWEEN ? AND ?"); params.add(f.hourMin()); params.add(f.hourMax()); }
        if (f.weather() != null) { c.add("weather = ?"); params.add(f.weather()); }
        if (f.roadType() != null) { c.add("road_type = ?"); params.add(f.roadType()); }
        if (f.accidentType() != null) { c.add("accident_type = ?"); params.add(f.accidentType()); }
        if (f.primaryCause() != null) { c.add("primary_cause = ?"); params.add(f.primaryCause()); }
        return c.isEmpty() ? "" : " WHERE " + String.join(" AND ", c);
    }
}
