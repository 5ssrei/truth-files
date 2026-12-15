package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.truthfiles.policedb.Dimension;
import com.truthfiles.policedb.GroupCount;
import com.truthfiles.policedb.PoliceDbFilter;
import com.truthfiles.policedb.TrafficSnapshot;
import com.truthfiles.policedb.TrafficSqlEvaluator;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** 警政資料庫：數字與 SQL 一致、只回傳統計、少於 3 件遮蔽、白名單、需登入、查詢次數上限、附顯名聲明。 */
@AutoConfigureMockMvc
@TestPropertySource(properties = "app.police-db.max-queries-per-minute=40")
class PoliceDbIT extends MySqlIntegrationTest {

    private static final String[] COUNTIES = {"臺北市", "臺中市", "高雄市"};
    private static final String[] WEATHERS = {"晴", "雨", "陰"};
    private static final String[] ROADS = {"市區道路", "省道"};
    private static final String[] TYPES = {"車與車／側撞", "車與車／追撞", "人與車／其他"};
    private static final String[] CAUSES = {"未注意車前狀態", "未保持行車安全距離", "酒醉(後)駕駛"};

    @Autowired MockMvc mvc;
    @Autowired TrafficSnapshot snapshot;
    @Autowired TrafficSqlEvaluator sql;

    @BeforeEach
    void fixture() {
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        jdbc.update("DELETE FROM open_traffic_accidents");
        long b = TrafficFixture.batch(jdbc, "測試資料集（非公開資料）");
        for (int i = 0; i < 120; i++) {
            TrafficFixture.row(jdbc, b, i % 10 == 0 ? "A1" : "A2",
                    String.format("%d-%02d-%02d %02d:%02d:00", i % 4 == 0 ? 2024 : 2025, 1 + i % 12, 1 + i % 28, (i * 7) % 24, i % 60),
                    COUNTIES[i % 3], WEATHERS[i % 3 == 0 ? 1 : (i % 5 == 0 ? 2 : 0)], ROADS[i % 2], TYPES[i % 3],
                    CAUSES[(i / 3) % 3], i % 10 == 0 ? 1 : 0, i % 10 == 0 ? 0 : 1 + i % 2);
        }
        // 只有 1 件的格子（用來測試遮蔽）
        TrafficFixture.row(jdbc, b, "A1", "2025-06-01 03:00:00", "花蓮縣", "霧或煙", "縣道", "車輛本身／其他",
                "罕見肇因", 2, 0);
        snapshot.invalidate();
    }

    @Test
    void snapshotMatchesSqlForManyFiltersAndGroupings() {
        List<PoliceDbFilter> filters = List.of(
                PoliceDbFilter.ALL,
                new PoliceDbFilter(2025, null, null, null, null, null, null, null, null, null),
                new PoliceDbFilter(2025, "A1", null, null, null, null, null, null, null, null),
                new PoliceDbFilter(null, null, "臺北市", null, 20, 23, null, null, null, null),
                new PoliceDbFilter(2025, null, null, 3, null, null, "雨", null, null, null),
                new PoliceDbFilter(null, "A2", "高雄市", null, null, null, null, "省道", "車與車／追撞", null),
                new PoliceDbFilter(2024, null, null, null, 0, 6, null, null, null, "未注意車前狀態"));
        int compared = 0;
        for (PoliceDbFilter f : filters) {
            TrafficSnapshot.Result r = snapshot.query(f, null);
            assertThat(r.total()).as(f.describe()).isEqualTo(sql.count(f));
            for (Dimension d : Dimension.values()) {
                List<GroupCount> mem = snapshot.query(f, d).groups();
                List<GroupCount> db = sql.groupBy(f, d);
                assertThat(sortByLabel(mem)).as(f.describe() + " by " + d).isEqualTo(sortByLabel(db));
                compared++;
            }
        }
        assertThat(compared).isEqualTo(filters.size() * Dimension.values().length);
    }

    @Test
    void queryReturnsOnlyAggregatesWithAttribution() throws Exception {
        String token = register("pdb01");
        String body = call(json(post("/api/police-db/query"),
                "{\"filter\":{\"year\":2025,\"accidentClass\":\"A1\"},\"groupBy\":\"COUNTY\"}"), status().isOk(), token);
        long expected = sql.count(new PoliceDbFilter(2025, "A1", null, null, null, null, null, null, null, null)).accidents();
        assertThat(((Number) JsonPath.read(body, "$.accidents")).longValue()).isEqualTo(expected);
        assertThat((String) JsonPath.read(body, "$.description")).contains("2025 年", "A1", "全國");
        assertThat((String) JsonPath.read(body, "$.sources[0].attribution[1]")).contains("政府資料開放授權條款");
        // 絕不出現單一事故的地點、時間、座標、編號
        for (String forbidden : List.of("FIXTURE-LOCATION", "測試區", "location", "district", "latitude", "longitude",
                "23.5", "120.5", "occurredAt", "accidentId", "recordHash", "record_hash")) {
            assertThat(body).as(forbidden).doesNotContain(forbidden);
        }
    }

    @Test
    void cellsUnderThreeAreSuppressed() throws Exception {
        String token = register("pdb02");
        String one = call(json(post("/api/police-db/query"), "{\"filter\":{\"county\":\"花蓮縣\"}}"), status().isOk(), token);
        assertThat((Boolean) JsonPath.read(one, "$.suppressed")).isTrue();
        assertThat((Object) JsonPath.read(one, "$.accidents")).isNull();
        assertThat((Object) JsonPath.read(one, "$.deaths")).isNull();
        assertThat((Object) JsonPath.read(one, "$.sharePercent")).isNull();

        String grouped = call(json(post("/api/police-db/query"), "{\"groupBy\":\"COUNTY\"}"), status().isOk(), token);
        List<Map<String, Object>> groups = JsonPath.read(grouped, "$.groups");
        Map<String, Object> hualien = groups.stream().filter(g -> "花蓮縣".equals(g.get("label"))).findFirst().orElseThrow();
        assertThat(hualien.get("suppressed")).isEqualTo(true);
        assertThat(hualien.get("accidents")).isNull();
        assertThat(hualien.get("deaths")).isNull();
        Map<String, Object> taipei = groups.stream().filter(g -> "臺北市".equals(g.get("label"))).findFirst().orElseThrow();
        assertThat(taipei.get("suppressed")).isEqualTo(false);
        assertThat(((Number) taipei.get("accidents")).longValue()).isEqualTo(40);
    }

    @Test
    void optionsAndValidation() throws Exception {
        String token = register("pdb03");
        String options = call(get("/api/police-db/options"), status().isOk(), token);
        assertThat((List<String>) JsonPath.read(options, "$.counties")).startsWith("臺北市").contains("花蓮縣");
        assertThat((List<Integer>) JsonPath.read(options, "$.years")).containsExactly(2024, 2025);
        assertThat(((Number) JsonPath.read(options, "$.minCell")).intValue()).isEqualTo(3);
        assertThat(options).contains("政府資料開放授權條款");
        assertThat(options).doesNotContain("FIXTURE-LOCATION").doesNotContain("測試區");

        call(json(post("/api/police-db/query"), "{\"filter\":{\"county\":\"不存在市\"}}"), status().isBadRequest(), token);
        call(json(post("/api/police-db/query"), "{\"filter\":{\"county\":\"臺北市' OR 1=1 --\"}}"), status().isBadRequest(), token);
        call(json(post("/api/police-db/query"), "{\"filter\":{\"hourFrom\":20,\"hourTo\":3}}"), status().isBadRequest(), token);
        call(json(post("/api/police-db/query"), "{\"groupBy\":\"DISTRICT\"}"), status().isBadRequest(), token);
        call(json(post("/api/police-db/query"), "{\"groupBy\":\"LOCATION_TEXT\"}"), status().isBadRequest(), token);
    }

    @Test
    void requiresLoginAndRateLimits() throws Exception {
        call(get("/api/police-db/options"), status().isUnauthorized(), null);
        call(json(post("/api/police-db/query"), "{}"), status().isUnauthorized(), null);
        String token = register("pdb04");
        for (int i = 0; i < 40; i++) call(json(post("/api/police-db/query"), "{}"), status().isOk(), token);
        call(json(post("/api/police-db/query"), "{}"), status().isTooManyRequests(), token);
        // 其他玩家不受影響
        call(json(post("/api/police-db/query"), "{}"), status().isOk(), register("pdb05"));
    }

    @Test
    void reloadsWhenNewDataIsImported() throws Exception {
        String token = register("pdb06");
        long before = ((Number) JsonPath.read(call(json(post("/api/police-db/query"), "{}"), status().isOk(), token),
                "$.accidents")).longValue();
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        long b = TrafficFixture.batch(jdbc, "測試資料集二（非公開資料）");
        TrafficFixture.row(jdbc, b, "A2", "2025-02-02 10:00:00", "臺北市", "晴", "市區道路", "車與車／側撞", "未注意車前狀態", 0, 1);
        long after = ((Number) JsonPath.read(call(json(post("/api/police-db/query"), "{}"), status().isOk(), token),
                "$.accidents")).longValue();
        assertThat(after).isEqualTo(before + 1);
    }

    private static List<GroupCount> sortByLabel(List<GroupCount> g) {
        List<GroupCount> out = new ArrayList<>(g);
        out.sort((a, b) -> a.label().compareTo(b.label()));
        return out;
    }

    private String register(String username) throws Exception {
        String body = "{\"username\":\"" + username + "\",\"email\":\"" + username + "@example.com\","
                + "\"password\":\"password123\",\"displayName\":\"" + username + "\"}";
        return JsonPath.read(call(json(post("/api/auth/register"), body), status().isCreated(), null), "$.token");
    }

    private static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder req, String body) {
        return req.contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private String call(MockHttpServletRequestBuilder req, ResultMatcher expected, String token) throws Exception {
        if (token != null) req.header("Authorization", "Bearer " + token);
        return mvc.perform(req).andExpect(expected).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }
}
