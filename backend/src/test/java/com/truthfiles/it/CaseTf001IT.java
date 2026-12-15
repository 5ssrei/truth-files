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

/** 正式案件 TF-001：資料完整性、可破案性、計分與機密不外洩。 */
@AutoConfigureMockMvc
class CaseTf001IT extends MySqlIntegrationTest {

    /** secret_notes／ai_persona_prompt／解答中才有的字句，破案前不可出現在任何回應。 */
    private static final List<String> SECRET_FRAGMENTS = List.of(
            "挪用公款", "你是周志豪", "你是陳美玲", "干擾線索", "與命案無關", "布置成肇事逃逸", "keyEvidence", "redHerring");

    private static final List<String> LOCATIONS = List.of("事故現場（路口）", "振宇貨運倉庫", "公司辦公室", "林家");

    @Autowired MockMvc mvc;

    private final List<String> beforeSolved = new ArrayList<>();

    @Override
    protected Resource seedScript() {
        return new FileSystemResource(Path.of("..", "database", "seed_tf001.sql"));
    }

    @Test
    void seedDataMatchesCaseDesign() {
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        Map<String, Object> c = jdbc.queryForMap("SELECT case_id, status, max_score FROM cases WHERE case_code = 'TF-001'");
        Object caseId = c.get("case_id");
        assertThat(c.get("status")).isEqualTo("PUBLISHED");
        assertThat(((Number) c.get("max_score")).intValue()).isEqualTo(1000);
        assertThat(count("SELECT COUNT(*) FROM case_suspects WHERE case_id = ?", caseId)).isEqualTo(4);
        assertThat(count("SELECT COUNT(*) FROM case_evidence WHERE case_id = ?", caseId)).isEqualTo(12);
        assertThat(count("SELECT COUNT(DISTINCT found_location) FROM case_evidence WHERE case_id = ?", caseId)).isEqualTo(4);
        assertThat(count("SELECT COUNT(*) FROM case_evidence WHERE case_id = ? AND is_key_evidence", caseId)).isEqualTo(7);
        // 基本分 500 + 關鍵證據 500 = 滿分 1000
        assertThat(count("SELECT SUM(points) FROM case_evidence WHERE case_id = ? AND is_key_evidence", caseId)).isEqualTo(500);
        assertThat(count("SELECT COUNT(*) FROM case_clues WHERE case_id = ?", caseId)).isEqualTo(5);
        assertThat(jdbc.queryForObject("""
                SELECT s.name FROM case_solutions sol
                JOIN case_suspects cs ON cs.case_suspect_id = sol.murderer_case_suspect_id
                JOIN suspects s ON s.suspect_id = cs.suspect_id
                WHERE sol.case_id = ?""", String.class, caseId)).isEqualTo("周志豪");
        // 每則提示需要的證據都屬於本案
        assertThat(count("""
                SELECT COUNT(*) FROM case_clues cc
                LEFT JOIN case_evidence ce ON ce.case_evidence_id = cc.required_case_evidence_id
                WHERE cc.case_id = ? AND cc.required_case_evidence_id IS NOT NULL
                  AND (ce.case_id IS NULL OR ce.case_id <> cc.case_id)""", caseId)).isZero();
        // 中文正確寫入（utf8mb4）
        assertThat(jdbc.queryForObject("SELECT title FROM cases WHERE case_code = 'TF-001'", String.class))
                .isEqualTo("雨夜的最後一通電話");
    }

    @Test
    void perfectPlaythroughScores1000() throws Exception {
        String token = register("perfect01");
        int caseId = caseId();
        int pid = JsonPath.read(call(post("/api/cases/" + caseId + "/start"), status().isOk(), token), "$.progressId");

        String locs = call(get("/api/cases/" + caseId + "/evidence"), status().isOk(), null);
        assertThat(JsonPath.<List<String>>read(locs, "$[*].location")).containsExactlyElementsOf(LOCATIONS);

        int total = 0;
        for (String loc : LOCATIONS) {
            String res = call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"" + loc + "\"}"),
                    status().isOk(), token);
            total += JsonPath.<List<Object>>read(res, "$.newlyCollected").size();
        }
        assertThat(total).isEqualTo(12);

        String suspects = call(get("/api/cases/" + caseId + "/suspects"), status().isOk(), null);
        assertThat(JsonPath.<List<String>>read(suspects, "$[*].name")).containsExactly("陳美玲", "周志豪", "王建國", "林思妤");
        int zhou = JsonPath.<List<Integer>>read(suspects, "$[?(@.name == '周志豪')].caseSuspectId").get(0);

        assertNoSecrets();

        String result = call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":" + zhou + "}"),
                status().isOk(), token);
        assertThat(JsonPath.<Boolean>read(result, "$.correct")).isTrue();
        assertThat(JsonPath.<Integer>read(result, "$.scoreAwarded")).isEqualTo(1000);
        assertThat(JsonPath.<String>read(result, "$.solution.murdererName")).isEqualTo("周志豪");
    }

    @Test
    void allFiveHintsUnlockInOrderAfterCollectingEvidence() throws Exception {
        String token = register("hinter01");
        int caseId = caseId();
        int pid = JsonPath.read(call(post("/api/cases/" + caseId + "/start"), status().isOk(), token), "$.progressId");

        // 沒有證據時只有第 1 則提示
        assertThat(JsonPath.<String>read(call(post("/api/progress/" + pid + "/hint"), status().isOk(), token), "$.content"))
                .startsWith("雨天緊急煞車");
        call(post("/api/progress/" + pid + "/hint"), status().isConflict(), token);

        for (String loc : LOCATIONS) {
            call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"" + loc + "\"}"), status().isOk(), token);
        }
        List<String> hints = new ArrayList<>();
        for (int i = 0; i < 4; i++) {
            hints.add(JsonPath.read(call(post("/api/progress/" + pid + "/hint"), status().isOk(), token), "$.content"));
        }
        assertThat(hints).hasSize(4);
        assertThat(hints.get(0)).startsWith("屍斑");
        assertThat(hints.get(3)).startsWith("有人說 10 點就回家了");
        call(post("/api/progress/" + pid + "/hint"), status().isConflict(), token);
        assertNoSecrets();

        String suspects = call(get("/api/cases/" + caseId + "/suspects"), status().isOk(), null);
        int zhou = JsonPath.<List<Integer>>read(suspects, "$[?(@.name == '周志豪')].caseSuspectId").get(0);
        String result = call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":" + zhou + "}"),
                status().isOk(), token);
        // 500 + 500 − 5 × 50 = 750
        assertThat(JsonPath.<Integer>read(result, "$.scoreAwarded")).isEqualTo(750);
    }

    // ---------------------------------------------------------------- helpers

    private int caseId() {
        return new JdbcTemplate(dataSource).queryForObject("SELECT case_id FROM cases WHERE case_code = 'TF-001'", Integer.class);
    }

    private int count(String sql, Object arg) {
        return new JdbcTemplate(dataSource).queryForObject(sql, Integer.class, arg);
    }

    private String register(String username) throws Exception {
        String body = "{\"username\":\"" + username + "\",\"email\":\"" + username + "@example.com\","
                + "\"password\":\"password123\",\"displayName\":\"" + username + "\"}";
        return JsonPath.read(call(json(post("/api/auth/register"), body), status().isCreated(), null), "$.token");
    }

    private static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder b, String body) {
        return b.contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private String call(MockHttpServletRequestBuilder req, ResultMatcher expected, String token) throws Exception {
        if (token != null) req.header("Authorization", "Bearer " + token);
        String body = mvc.perform(req).andExpect(expected).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
        beforeSolved.add(body);
        return body;
    }

    private void assertNoSecrets() {
        for (String body : beforeSolved) {
            for (String s : SECRET_FRAGMENTS) assertThat(body).as("不可外洩：" + s).doesNotContain(s);
        }
    }
}
