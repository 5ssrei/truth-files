package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.sql.Connection;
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
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** 封存檔案 TF-003～TF-008：列表看得到公開摘要，其他 API 一律 423，不能被玩。 */
@AutoConfigureMockMvc
class LockedCasesIT extends MySqlIntegrationTest {

    @Autowired MockMvc mvc;
    private JdbcTemplate jdbc;
    private List<Long> lockedIds;

    @Override
    protected Resource seedScript() {
        return new FileSystemResource(Path.of("..", "database", "seed_tf001.sql"));
    }

    @BeforeEach
    void seedOtherCases() throws Exception {
        try (Connection c = dataSource.getConnection()) {
            ScriptUtils.executeSqlScript(c, new FileSystemResource(Path.of("..", "database", "seed_tf002.sql")));
            ScriptUtils.executeSqlScript(c, new FileSystemResource(Path.of("..", "database", "seed_locked_cases.sql")));
        }
        jdbc = new JdbcTemplate(dataSource);
        lockedIds = jdbc.queryForList("SELECT case_id FROM cases WHERE status = 'LOCKED' ORDER BY case_code", Long.class);
    }

    @Test
    void listShowsPlayableCasesFirstThenLockedWithPublicFieldsOnly() throws Exception {
        String body = call(get("/api/cases"), status().isOk(), null);
        assertThat((List<String>) JsonPath.read(body, "$[*].caseCode")).containsExactly(
                "TF-001", "TF-002", "TF-003", "TF-004", "TF-005", "TF-006", "TF-007", "TF-008");
        assertThat((List<String>) JsonPath.read(body, "$[*].status")).containsExactly(
                "PUBLISHED", "PUBLISHED", "LOCKED", "LOCKED", "LOCKED", "LOCKED", "LOCKED", "LOCKED");
        List<Map<String, Object>> locked = JsonPath.read(body, "$[?(@.status == 'LOCKED')]");
        for (Map<String, Object> c : locked) {
            assertThat(c.keySet()).containsExactlyInAnyOrder(
                    "caseId", "caseCode", "title", "summary", "location", "difficulty", "maxScore", "status");
            assertThat(c.get("location")).isNull();
            assertThat(c.get("maxScore")).isNull();
            assertThat((String) c.get("summary")).isNotBlank();
        }
        // TF-001、TF-002 的內容不受影響
        assertThat((Integer) JsonPath.read(body, "$[0].maxScore")).isEqualTo(1000);
        assertThat((String) JsonPath.read(body, "$[1].title")).isEqualTo("被竄改的安全報告");
    }

    @Test
    void lockedCasesHaveNoSuspectsEvidenceOrSolution() {
        assertThat(lockedIds).hasSize(6);
        for (String table : List.of("case_suspects", "case_evidence", "case_clues", "case_solutions", "case_data_checks")) {
            assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM " + table
                    + " JOIN cases USING (case_id) WHERE status = 'LOCKED'", Integer.class)).as(table).isZero();
        }
    }

    @Test
    void everyCaseEndpointAnswers423() throws Exception {
        String token = register("locked1");
        for (Long id : lockedIds) {
            for (String path : List.of("", "/suspects", "/evidence")) {
                assertLocked(call(get("/api/cases/" + id + path), status().isLocked(), null));
            }
            assertLocked(call(post("/api/cases/" + id + "/start"), status().isLocked(), token));
            assertLocked(call(get("/api/leaderboard?caseId=" + id), status().isLocked(), null));
        }
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM user_case_progress", Integer.class)).isZero();
    }

    /** 就算資料庫裡出現封存案件的進度（正常流程不可能），也不能指認、查證或做其他操作。 */
    @Test
    void progressOnLockedCaseCannotBePlayed() throws Exception {
        String token = register("locked2");
        jdbc.update("INSERT INTO user_case_progress (user_id, case_id) SELECT user_id, ? FROM users", lockedIds.get(0));
        String p = "/api/progress/" + jdbc.queryForObject("SELECT progress_id FROM user_case_progress", Long.class);
        assertLocked(call(json(post(p + "/accuse"), "{\"caseSuspectId\":1}"), status().isLocked(), token));
        assertLocked(call(json(post(p + "/data-checks/1"), "{\"answer\":\"1\"}"), status().isLocked(), token));
        assertLocked(call(json(post(p + "/investigate"), "{\"location\":\"x\"}"), status().isLocked(), token));
        assertLocked(call(json(post("/api/police-db/query"), "{\"filter\":{},\"progressId\":" + p.replaceAll("\\D", "") + "}"),
                status().isLocked(), token));
        for (String path : List.of("", "/inventory", "/hints", "/data-checks", "/solution", "/analyze")) {
            assertLocked(call(get(p + path), status().isLocked(), token));
        }
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM accusations", Integer.class)).isZero();
    }

    private static void assertLocked(String body) {
        assertThat((String) JsonPath.read(body, "$.message")).isEqualTo("此檔案尚未解密");
    }

    private String register(String username) throws Exception {
        return JsonPath.read(call(json(post("/api/auth/register"), """
                {"username":"%s","email":"%s@example.com","password":"password123","displayName":"%s"}"""
                .formatted(username, username, username)), status().isCreated(), null), "$.token");
    }

    private static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder b, String body) {
        return b.contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private String call(MockHttpServletRequestBuilder b, ResultMatcher expected, String token) throws Exception {
        if (token != null) b.header("Authorization", "Bearer " + token);
        return mvc.perform(b).andExpect(expected).andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
    }
}
