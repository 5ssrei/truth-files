package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/**
 * 正式案件 TF-002：警政資料庫查證任務。
 * 測試資料庫裡放的是「測試事故列」（不是公開資料），所以正確答案和正式資料不同——
 * 這正好證明答案是由後端即時計算，不是寫死在程式或種子資料裡。
 */
@AutoConfigureMockMvc
class CaseTf002IT extends MySqlIntegrationTest {

    private static final List<String> SECRET_FRAGMENTS = List.of(
            "你是葉宗翰", "你是鄭立誠", "600 萬預審補助", "干擾線索", "與命案無關", "擦拭獎座後", "query_spec", "querySpec",
            "\"measure\"", "hourFrom", "\"base\"", "PRIMARY_CAUSE\"", "keyEvidence", "redHerring");

    private static final List<String> LOCATIONS = List.of("資料室（現場）", "研究中心大門", "評審辦公室", "許文心住處");

    @Autowired MockMvc mvc;

    private final List<String> beforeSolved = new ArrayList<>();
    private JdbcTemplate jdbc;
    private long batch;

    @Override
    protected Resource seedScript() {
        return new FileSystemResource(Path.of("..", "database", "seed_tf002.sql"));
    }

    /**
     * 測試事故列（2025 年 27 件）：22–23 時 7 件；雨天 6 件（22.2%）；
     * A1 共 5 件，肇因「分心駕駛」3 件、「酒醉(後)駕駛」2 件。
     */
    @BeforeEach
    void fixture() {
        jdbc = new JdbcTemplate(dataSource);
        batch = TrafficFixture.batch(jdbc, "測試資料集（非公開資料）");
        for (int i = 0; i < 27; i++) {
            int hour = i < 7 ? 22 + (i % 2) : 8 + (i % 10);
            String weather = i % 9 < 2 ? "雨" : "晴";
            String cls = i >= 20 && i < 25 ? "A1" : "A2";
            String cause = i >= 20 && i < 23 ? "恍神、緊張、心不在焉分心駕駛" : (i >= 23 && i < 25 ? "酒醉(後)駕駛" : "未注意車前狀態");
            TrafficFixture.row(jdbc, batch, cls, String.format("2025-%02d-10 %02d:15:00", 1 + i % 12, hour), "臺中市",
                    weather, "市區道路", "車與車／側撞", cause, cls.equals("A1") ? 1 : 0, cls.equals("A1") ? 0 : 1);
        }
        // 2024 年的資料不應算進 2025 年的答案
        TrafficFixture.row(jdbc, batch, "A1", "2024-05-05 22:30:00", "臺中市", "雨", "市區道路", "車與車／側撞",
                "酒醉(後)駕駛", 1, 0);
        TrafficFixture.row(jdbc, batch, "A1", "2024-05-06 22:30:00", "臺中市", "雨", "市區道路", "車與車／側撞",
                "酒醉(後)駕駛", 1, 0);
        trafficSnapshot.invalidate();
    }

    @Test
    void seedMatchesCaseDesign() {
        Object caseId = jdbc.queryForObject("SELECT case_id FROM cases WHERE case_code = 'TF-002'", Object.class);
        assertThat(count("SELECT COUNT(*) FROM case_suspects WHERE case_id = ?", caseId)).isEqualTo(4);
        assertThat(count("SELECT COUNT(*) FROM case_evidence WHERE case_id = ? AND obtained_by = 'INVESTIGATE'", caseId)).isEqualTo(11);
        assertThat(count("SELECT COUNT(*) FROM case_evidence WHERE case_id = ? AND obtained_by = 'DATA_CHECK'", caseId)).isEqualTo(3);
        assertThat(count("SELECT SUM(points) FROM case_evidence WHERE case_id = ? AND is_key_evidence", caseId)).isEqualTo(500);
        // 3 題、3 種答案類型、維度各不相同
        assertThat(jdbc.queryForList("SELECT answer_type FROM case_data_checks WHERE case_id = ? ORDER BY check_order",
                String.class, caseId)).containsExactly("INTEGER", "PERCENT", "CATEGORY");
        // 種子資料不含任何答案數字（只有計算方式）
        String specs = String.join(" ", jdbc.queryForList(
                "SELECT CAST(query_spec AS CHAR) FROM case_data_checks WHERE case_id = ?", String.class, caseId));
        assertThat(specs).doesNotContain("15217", "10.5", "恍神");
        assertThat(jdbc.queryForObject("""
                SELECT s.name FROM case_solutions sol JOIN case_suspects cs ON cs.case_suspect_id = sol.murderer_case_suspect_id
                JOIN suspects s ON s.suspect_id = cs.suspect_id WHERE sol.case_id = ?""", String.class, caseId))
                .isEqualTo("葉宗翰");
    }

    @Test
    void mustCompleteAllDataChecksBeforeAccusing() throws Exception {
        String token = register("tf2a");
        long caseId = caseId();
        String detail = call(get("/api/cases/" + caseId), status().isOk(), null);
        assertThat((Integer) JsonPath.read(detail, "$.dataChecks")).isEqualTo(3);
        int pid = JsonPath.read(call(post("/api/cases/" + caseId + "/start"), status().isOk(), token), "$.progressId");

        // 警政資料庫的證據不能用搜查取得，也不在地點清單
        String locs = call(get("/api/cases/" + caseId + "/evidence"), status().isOk(), null);
        assertThat((List<String>) JsonPath.read(locs, "$[*].location")).containsExactlyElementsOf(LOCATIONS);
        call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"警政資料庫\"}"), status().isNotFound(), token);
        for (String loc : LOCATIONS) {
            call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"" + loc + "\"}"), status().isOk(), token);
        }

        String checks = call(get("/api/progress/" + pid + "/data-checks"), status().isOk(), token);
        assertThat((Integer) JsonPath.read(checks, "$.total")).isEqualTo(3);
        assertThat((Integer) JsonPath.read(checks, "$.completed")).isZero();
        assertThat((String) JsonPath.read(checks, "$.sources[0].attribution[1]")).contains("政府資料開放授權條款");
        List<Integer> ids = JsonPath.read(checks, "$.checks[*].checkId");
        List<String> choices = JsonPath.read(checks, "$.checks[2].choices");
        assertThat(choices).contains("恍神、緊張、心不在焉分心駕駛", "酒醉(後)駕駛", "未注意車前狀態");

        int suspectYe = suspectId(caseId, "葉宗翰");
        // 查證未完成 → 不能指認，也不算指認次數
        String blocked = call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":" + suspectYe + "}"),
                status().isConflict(), token);
        assertThat(blocked).contains("還缺少關鍵查證").contains("0／3");
        assertThat((Integer) JsonPath.read(call(get("/api/progress/" + pid), status().isOk(), token), "$.attempts")).isZero();

        // 第 1 題：答錯 → 不解鎖、不透露答案；格式錯誤 → 400 不計次
        String wrong = answer(pid, ids.get(0), "60000", status().isOk(), token);
        assertThat((Boolean) JsonPath.read(wrong, "$.correct")).isFalse();
        assertThat((Object) JsonPath.read(wrong, "$.unlockedEvidence")).isNull();
        assertThat((Object) JsonPath.read(wrong, "$.solvedAnswer")).isNull();
        assertThat(wrong).doesNotContain("\"7\"").doesNotContain("7 件");
        answer(pid, ids.get(0), "七件", status().isBadRequest(), token);
        String right = answer(pid, ids.get(0), "7", status().isOk(), token);
        assertThat((Boolean) JsonPath.read(right, "$.correct")).isTrue();
        assertThat((Integer) JsonPath.read(right, "$.attempts")).isEqualTo(2);
        assertThat((String) JsonPath.read(right, "$.solvedAnswer")).isEqualTo("7 件");
        assertThat((String) JsonPath.read(right, "$.unlockedEvidence.name")).isEqualTo("查證結果：夜間事故件數");
        // 重複答對：不重複解鎖
        String again = answer(pid, ids.get(0), "7", status().isOk(), token);
        assertThat((Boolean) JsonPath.read(again, "$.alreadySolved")).isTrue();
        assertThat((Object) JsonPath.read(again, "$.unlockedEvidence")).isNull();

        // 第 2 題：6 ÷ 27 = 22.2%（容許 ±0.1）
        assertThat((Boolean) JsonPath.read(answer(pid, ids.get(1), "30", status().isOk(), token), "$.correct")).isFalse();
        assertThat((Boolean) JsonPath.read(answer(pid, ids.get(1), "22.3%", status().isOk(), token), "$.correct")).isTrue();
        // 第 3 題：分心駕駛 3 件 > 酒駕 2 件（2024 年的兩件酒駕不算）
        assertThat((Boolean) JsonPath.read(answer(pid, ids.get(2), "酒醉(後)駕駛", status().isOk(), token), "$.correct")).isFalse();
        String r3 = answer(pid, ids.get(2), "恍神、緊張、心不在焉分心駕駛", status().isOk(), token);
        assertThat((Integer) JsonPath.read(r3, "$.completed")).isEqualTo(3);

        String inv = call(get("/api/progress/" + pid + "/inventory"), status().isOk(), token);
        assertThat((List<String>) JsonPath.read(inv, "$[*].name")).contains(
                "查證結果：夜間事故件數", "查證結果：雨天事故比例", "查證結果：A1 頭號肇因").hasSize(14);

        // 破案前所有回應都不含機密
        for (String body : beforeSolved) {
            for (String secret : SECRET_FRAGMENTS) assertThat(body).as(secret).doesNotContain(secret);
        }

        String result = call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":" + suspectYe + "}"),
                status().isOk(), token);
        assertThat((Boolean) JsonPath.read(result, "$.correct")).isTrue();
        assertThat((Integer) JsonPath.read(result, "$.scoreAwarded")).isEqualTo(1000);
        assertThat((String) JsonPath.read(result, "$.solution.murdererName")).isEqualTo("葉宗翰");
        // 結案後不能再查證
        answer(pid, ids.get(1), "22.2", status().isConflict(), token);
    }

    @Test
    void answerIsComputedLiveFromTheDatabase() throws Exception {
        String token = register("tf2b");
        long caseId = caseId();
        int pid = JsonPath.read(call(post("/api/cases/" + caseId + "/start"), status().isOk(), token), "$.progressId");
        List<Integer> ids = JsonPath.read(call(get("/api/progress/" + pid + "/data-checks"), status().isOk(), token),
                "$.checks[*].checkId");
        // 多匯入一件 22 時的事故 → 正確答案從 7 變成 8
        TrafficFixture.row(jdbc, batch, "A2", "2025-08-08 22:45:00", "臺中市", "晴", "市區道路", "車與車／側撞",
                "未注意車前狀態", 0, 1);
        assertThat((Boolean) JsonPath.read(answer(pid, ids.get(0), "7", status().isOk(), token), "$.correct")).isFalse();
        assertThat((Boolean) JsonPath.read(answer(pid, ids.get(0), "8", status().isOk(), token), "$.correct")).isTrue();
    }

    @Test
    void otherPlayersCannotSeeOrAnswerMyChecks() throws Exception {
        String owner = register("tf2c");
        long caseId = caseId();
        int pid = JsonPath.read(call(post("/api/cases/" + caseId + "/start"), status().isOk(), owner), "$.progressId");
        List<Integer> ids = JsonPath.read(call(get("/api/progress/" + pid + "/data-checks"), status().isOk(), owner),
                "$.checks[*].checkId");
        String other = register("tf2d");
        call(get("/api/progress/" + pid + "/data-checks"), status().isNotFound(), other);
        answer(pid, ids.get(0), "7", status().isNotFound(), other);
        call(get("/api/progress/" + pid + "/data-checks"), status().isUnauthorized(), null);
        // 不存在或不屬於本案的題目
        answer(pid, 999999, "7", status().isNotFound(), owner);
    }

    // ------------------------------------------------------------------

    private String answer(int pid, int checkId, String ans, ResultMatcher expected, String token) throws Exception {
        return call(json(post("/api/progress/" + pid + "/data-checks/" + checkId), "{\"answer\":\"" + ans + "\"}"),
                expected, token);
    }

    private long caseId() {
        return jdbc.queryForObject("SELECT case_id FROM cases WHERE case_code = 'TF-002'", Long.class);
    }

    private int suspectId(long caseId, String name) {
        return jdbc.queryForObject("""
                SELECT cs.case_suspect_id FROM case_suspects cs JOIN suspects s ON s.suspect_id = cs.suspect_id
                WHERE cs.case_id = ? AND s.name = ?""", Integer.class, caseId, name);
    }

    private int count(String sql, Object arg) {
        Number n = jdbc.queryForObject(sql, Number.class, arg);
        return n == null ? 0 : n.intValue();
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
        String body = mvc.perform(req).andExpect(expected).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
        beforeSolved.add(body);
        return body;
    }
}
