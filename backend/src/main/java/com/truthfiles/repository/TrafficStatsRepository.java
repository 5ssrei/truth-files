package com.truthfiles.repository;

import com.truthfiles.dto.TrafficStatsDto;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** 公開交通事故統計（對應 queries.sql #13–#17）。 */
@Repository
public class TrafficStatsRepository {

    private final JdbcTemplate jdbc;

    public TrafficStatsRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public record Totals(long totalRows, LocalDateTime earliest, LocalDateTime latest) {}

    public Totals totals() {
        return jdbc.queryForObject(
                "SELECT COUNT(*) AS total_rows, MIN(occurred_at) AS earliest, MAX(occurred_at) AS latest "
                        + "FROM open_traffic_accidents",
                (rs, i) -> new Totals(rs.getLong("total_rows"), toLdt(rs.getTimestamp("earliest")),
                        toLdt(rs.getTimestamp("latest"))));
    }

    public List<TrafficStatsDto.YearClass> byYear() {
        return jdbc.query("""
                SELECT occurred_year, accident_class, COUNT(*) AS accidents,
                       COALESCE(SUM(death_count), 0) AS deaths, COALESCE(SUM(injury_count), 0) AS injuries
                FROM open_traffic_accidents
                GROUP BY occurred_year, accident_class
                ORDER BY occurred_year, accident_class
                """, (rs, i) -> new TrafficStatsDto.YearClass(rs.getInt("occurred_year"),
                rs.getString("accident_class"), rs.getLong("accidents"), rs.getLong("deaths"),
                rs.getLong("injuries")));
    }

    public List<TrafficStatsDto.County> byCounty() {
        return jdbc.query("""
                SELECT county, COUNT(*) AS accidents,
                       ROUND(AVG(death_count + injury_count), 3) AS avg_casualty
                FROM open_traffic_accidents
                WHERE county IS NOT NULL
                GROUP BY county
                ORDER BY accidents DESC
                """, (rs, i) -> new TrafficStatsDto.County(rs.getString("county"), rs.getLong("accidents"),
                rs.getBigDecimal("avg_casualty")));
    }

    public List<TrafficStatsDto.Hour> byHour() {
        return jdbc.query("""
                SELECT occurred_hour, COUNT(*) AS accidents
                FROM open_traffic_accidents
                GROUP BY occurred_hour
                ORDER BY occurred_hour
                """, (rs, i) -> new TrafficStatsDto.Hour(rs.getInt("occurred_hour"), rs.getLong("accidents")));
    }

    public List<TrafficStatsDto.Cause> topCauses(int limit) {
        return jdbc.query("""
                SELECT primary_cause, COUNT(*) AS accidents
                FROM open_traffic_accidents
                WHERE primary_cause IS NOT NULL
                GROUP BY primary_cause
                ORDER BY accidents DESC
                LIMIT ?
                """, (rs, i) -> new TrafficStatsDto.Cause(rs.getString("primary_cause"), rs.getLong("accidents")),
                limit);
    }

    /** 資料版本：成功匯入批次的數量與最後一筆（快取是否需要重算）。 */
    public String dataVersion() {
        return jdbc.queryForObject(
                "SELECT CONCAT(COUNT(*), ':', COALESCE(MAX(batch_id), 0), ':', COALESCE(MAX(finished_at), '')) "
                        + "FROM data_import_batches WHERE status = 'SUCCESS'", String.class);
    }

    /** 目前最大的事故編號（資料版本的一部分；用主鍵，幾乎不花時間）。 */
    public long maxAccidentId() {
        Long id = jdbc.queryForObject("SELECT COALESCE(MAX(accident_id), 0) FROM open_traffic_accidents", Long.class);
        return id == null ? 0 : id;
    }

    /** 已成功匯入的資料集（來源、授權與顯名聲明）。 */
    public List<TrafficStatsDto.Source> sources() {
        return jdbc.query("""
                SELECT dataset_name, source_agency, source_url, license_name, license_url
                FROM data_import_batches
                WHERE status = 'SUCCESS'
                GROUP BY dataset_name, source_agency, source_url, license_name, license_url
                ORDER BY MIN(batch_id)
                """, (rs, i) -> {
            String dataset = rs.getString("dataset_name");
            String agency = rs.getString("source_agency");
            String licenseUrl = rs.getString("license_url") == null ? "https://data.gov.tw/license" : rs.getString("license_url");
            return new TrafficStatsDto.Source(dataset, agency, rs.getString("source_url"),
                    rs.getString("license_name"), licenseUrl, List.of(
                            agency + " " + dataset,
                            "此開放資料依政府資料開放授權條款 (Open Government Data License) 進行公眾釋出，"
                                    + "使用者於遵守本條款各項規定之前提下，得利用之。",
                            "政府資料開放授權條款：" + licenseUrl));
        });
    }

    private static LocalDateTime toLdt(Timestamp ts) {
        return ts == null ? null : ts.toLocalDateTime();
    }
}
