package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;

/**
 * /api/stats/traffic：數字與 SQL 一致、附來源與顯名聲明、匯入新批次後快取會更新。
 * 這裡寫入的是只存在測試暫時資料庫的「測試資料」，不是公開資料。
 */
@AutoConfigureMockMvc
class TrafficStatsIT extends MySqlIntegrationTest {

    @Autowired MockMvc mvc;

    @Test
    void statsMatchSqlIncludeAttributionAndRefreshAfterNewBatch() throws Exception {
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        // it-seed.sql 內有其他測試用的事故列，這個測試從空表開始
        jdbc.update("DELETE FROM open_traffic_accidents");
        jdbc.update("DELETE FROM data_import_batches");
        long b1 =batch(jdbc, "測試資料集甲（非公開資料）", "aa");
        row(jdbc, b1, "A1", "2025-01-01 08:00:00", "臺北市", 1, 0, "酒後駕車", "h1");
        row(jdbc, b1, "A2", "2025-01-01 08:30:00", "臺北市", 0, 2, "未注意車前狀態", "h2");
        row(jdbc, b1, "A2", "2025-03-05 18:10:00", "臺南市", 0, 1, "未注意車前狀態", "h3");

        Map<String, Object> s = stats();
        assertThat(((Number) s.get("totalRows")).longValue())
                .isEqualTo(jdbc.queryForObject("SELECT COUNT(*) FROM open_traffic_accidents", Long.class));
        List<Map<String, Object>> years = cast(s.get("byYear"));
        assertThat(years).hasSize(2);
        assertThat(years.get(1)).containsEntry("accidentClass", "A2").containsEntry("injuries", 3);
        List<Map<String, Object>> counties = cast(s.get("byCounty"));
        assertThat(counties.get(0)).containsEntry("county", "臺北市").containsEntry("accidents", 2);
        assertThat(cast(s.get("topCauses")).get(0)).containsEntry("cause", "未注意車前狀態").containsEntry("accidents", 2);
        assertThat(cast(s.get("byHour")).stream().mapToLong(h -> ((Number) h.get("accidents")).longValue()).sum()).isEqualTo(3);

        List<Map<String, Object>> sources = cast(s.get("sources"));
        assertThat(sources).hasSize(1);
        assertThat(sources.get(0)).containsEntry("licenseName", "政府資料開放授權條款－第1版");
        assertThat(cast2(sources.get(0).get("attribution")))
                .containsExactly("內政部警政署 測試資料集甲（非公開資料）",
                        "此開放資料依政府資料開放授權條款 (Open Government Data License) 進行公眾釋出，使用者於遵守本條款各項規定之前提下，得利用之。",
                        "政府資料開放授權條款：https://data.gov.tw/license");

        // 同一版本 → 快取（computedAt 不變）
        assertThat(stats().get("computedAt")).isEqualTo(s.get("computedAt"));

        // 匯入新批次 → 重新計算
        long b2 = batch(jdbc, "測試資料集乙（非公開資料）", "bb");
        row(jdbc, b2, "A2", "2024-12-31 23:00:00", "高雄市", 0, 1, "酒後駕車", "h4");
        Map<String, Object> after = stats();
        assertThat(((Number) after.get("totalRows")).longValue()).isEqualTo(4);
        assertThat(cast(after.get("sources"))).hasSize(2);
        assertThat(after.get("earliest")).asString().startsWith("2024-12-31");
    }

    private Map<String, Object> stats() throws Exception {
        String body = mvc.perform(get("/api/stats/traffic")).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
        return JsonPath.read(body, "$");
    }

    private static long batch(JdbcTemplate jdbc, String name, String shaSeed) {
        jdbc.update("""
                INSERT INTO data_import_batches (dataset_name, source_url, license_name, license_url, source_file,
                  file_sha256, status, finished_at)
                VALUES (?, 'https://example.test/dataset', '政府資料開放授權條款－第1版', 'https://data.gov.tw/license',
                  'test.csv', ?, 'SUCCESS', NOW())""", name, shaSeed.repeat(32));
        return jdbc.queryForObject("SELECT MAX(batch_id) FROM data_import_batches", Long.class);
    }

    private static void row(JdbcTemplate jdbc, long batch, String cls, String at, String county, int deaths,
                            int injuries, String cause, String hashSeed) {
        jdbc.update("""
                INSERT INTO open_traffic_accidents (batch_id, accident_class, record_hash, occurred_at, county,
                  death_count, injury_count, primary_cause)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)""", batch, cls, (hashSeed + "0".repeat(64)).substring(0, 64), at,
                county, deaths, injuries, cause);
    }

    @SuppressWarnings("unchecked")
    private static List<Map<String, Object>> cast(Object o) { return (List<Map<String, Object>>) o; }

    @SuppressWarnings("unchecked")
    private static List<String> cast2(Object o) { return (List<String>) o; }
}
