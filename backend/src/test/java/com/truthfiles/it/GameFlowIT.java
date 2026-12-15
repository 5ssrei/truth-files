package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.truthfiles.dto.AccuseRequest;
import com.truthfiles.service.AccusationService;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** 完整遊戲流程：註冊 → 開案 → 調查 → 提示 → 指認 → 排行榜，並檢查機密不外洩。 */
@AutoConfigureMockMvc
class GameFlowIT extends MySqlIntegrationTest {

    private static final List<String> SECRET_MARKERS = List.of(
            "SECRET_NOTE_MARKER", "PERSONA_MARKER", "MOTIVE_MARKER", "METHOD_MARKER", "EXPLANATION_MARKER",
            "is_key_evidence", "keyEvidence", "redHerring", "points", "passwordHash", "password_hash");

    @Autowired MockMvc mvc;
    @Autowired AccusationService accusationService;

    /** 破案前所有回應（含錯誤回應）都記錄下來，最後檢查不含機密。 */
    private final List<String> responsesBeforeSolved = new ArrayList<>();

    @Test
    void fullGameFlow() throws Exception {
        String token = register("detective1");

        // 案件列表只有已發布的案件
        String cases = call(get("/api/cases"), status().isOk(), null);
        assertThat(JsonPath.<List<Object>>read(cases, "$[*].caseId")).containsExactly(1);
        call(get("/api/cases/2"), status().isNotFound(), null);

        String suspects = call(get("/api/cases/1/suspects"), status().isOk(), null);
        assertThat(JsonPath.<List<Object>>read(suspects, "$[*].caseSuspectId")).containsExactly(11, 12, 13, 14);
        String locations = call(get("/api/cases/1/evidence"), status().isOk(), null);
        assertThat(JsonPath.<List<Object>>read(locations, "$[*].location")).containsExactly("畫廊大廳", "辦公室");

        // 開始案件（重複呼叫回傳同一筆進度）
        String start = call(post("/api/cases/1/start"), status().isOk(), token);
        int pid = JsonPath.read(start, "$.progressId");
        assertThat(JsonPath.<Integer>read(call(post("/api/cases/1/start"), status().isOk(), token), "$.progressId"))
                .isEqualTo(pid);

        // 提示：先拿到不需證據的提示一，之後沒有新提示
        String hint = call(post("/api/progress/" + pid + "/hint"), status().isOk(), token);
        assertThat(JsonPath.<String>read(hint, "$.content")).startsWith("提示一");
        call(post("/api/progress/" + pid + "/hint"), status().isConflict(), token);

        // 調查兩個地點；重複調查不會重複取得
        String lobby = call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"畫廊大廳\"}"),
                status().isOk(), token);
        assertThat(JsonPath.<List<Object>>read(lobby, "$.newlyCollected[*].name")).containsExactly("沾泥鞋印", "破碎相框");
        String again = call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"畫廊大廳\"}"),
                status().isOk(), token);
        assertThat(JsonPath.<List<Object>>read(again, "$.newlyCollected")).isEmpty();
        call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"辦公室\"}"), status().isOk(), token);
        call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"不存在\"}"),
                status().isNotFound(), token);

        String inventory = call(get("/api/progress/" + pid + "/inventory"), status().isOk(), token);
        assertThat(JsonPath.<List<Object>>read(inventory, "$")).hasSize(4);

        // 不屬於本案的嫌疑犯
        call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":999}"), status().isBadRequest(), token);

        // 已用提示可重新取得；破案前不可查看解答
        String used = call(get("/api/progress/" + pid + "/hints"), status().isOk(), token);
        assertThat(JsonPath.<List<Object>>read(used, "$[*].caseClueId")).containsExactly(201);
        call(get("/api/progress/" + pid + "/solution"), status().isConflict(), token);

        // 錯誤指認：不揭露答案
        String wrong = call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":11}"),
                status().isOk(), token);
        assertThat(JsonPath.<Boolean>read(wrong, "$.correct")).isFalse();
        assertThat(JsonPath.<Integer>read(wrong, "$.attemptsLeft")).isEqualTo(2);
        assertThat(JsonPath.<Object>read(wrong, "$.solution")).isNull();

        // 破案前的所有回應都不可含機密
        assertNoSecrets(responsesBeforeSolved);

        // 正確指認：500 + 關鍵證據 350 − 提示 50 − 錯誤指認 100 = 700，並揭露解答
        String right = call(json(post("/api/progress/" + pid + "/accuse"),
                "{\"caseSuspectId\":12,\"reasoning\":\"鞋印與監視器\"}"), status().isOk(), token);
        assertThat(JsonPath.<Boolean>read(right, "$.correct")).isTrue();
        assertThat(JsonPath.<Integer>read(right, "$.scoreAwarded")).isEqualTo(700);
        assertThat(JsonPath.<String>read(right, "$.status")).isEqualTo("SOLVED");
        assertThat(JsonPath.<String>read(right, "$.solution.explanation")).isEqualTo("EXPLANATION_MARKER");
        assertThat(JsonPath.<String>read(right, "$.solution.murdererName")).isEqualTo("嫌疑人乙");
        assertThat(right).doesNotContain("SECRET_NOTE_MARKER", "PERSONA_MARKER");

        // 破案後可重新查看解答
        String sol = call(get("/api/progress/" + pid + "/solution"), status().isOk(), token);
        assertThat(JsonPath.<String>read(sol, "$.explanation")).isEqualTo("EXPLANATION_MARKER");

        // 結案後不可再指認或調查
        call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":12}"), status().isConflict(), token);
        call(json(post("/api/progress/" + pid + "/investigate"), "{\"location\":\"辦公室\"}"),
                status().isConflict(), token);

        // 排行榜與個人紀錄
        String board = call(get("/api/leaderboard"), status().isOk(), null);
        assertThat(JsonPath.<Integer>read(board, "$[0].totalScore")).isEqualTo(700);
        assertThat(JsonPath.<Integer>read(board, "$[0].rank")).isEqualTo(1);
        String caseBoard = call(get("/api/leaderboard?caseId=1"), status().isOk(), null);
        assertThat(JsonPath.<String>read(caseBoard, "$[0].displayName")).isEqualTo("detective1 偵探");
        String me = call(get("/api/me"), status().isOk(), token);
        assertThat(JsonPath.<String>read(me, "$.records[0].status")).isEqualTo("SOLVED");
        assertThat(me).doesNotContain("password");

        // 資料庫中的紀錄（Transaction 結果）
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM accusations WHERE progress_id = ?", Integer.class, pid))
                .isEqualTo(2);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM user_evidence WHERE progress_id = ?", Integer.class, pid))
                .isEqualTo(4);
        assertThat(jdbc.queryForList("SELECT action_type FROM investigation_logs WHERE progress_id = ?", String.class,
                pid)).contains("VISIT_LOCATION", "COLLECT_EVIDENCE", "REQUEST_HINT", "ACCUSE");
    }

    @Test
    void threeWrongAccusationsFailTheCaseWithoutRevealingAnswer() throws Exception {
        String token = register("detective2");
        int pid = JsonPath.read(call(post("/api/cases/1/start"), status().isOk(), token), "$.progressId");
        for (int suspect : new int[] {11, 13, 14}) {
            call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":" + suspect + "}"),
                    status().isOk(), token);
        }
        String p = call(get("/api/progress/" + pid), status().isOk(), token);
        assertThat(JsonPath.<String>read(p, "$.status")).isEqualTo("FAILED");
        assertThat(JsonPath.<Integer>read(p, "$.score")).isZero();
        call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":12}"), status().isConflict(), token);
        call(get("/api/progress/" + pid + "/solution"), status().isConflict(), token);
        assertNoSecrets(responsesBeforeSolved);
    }

    @Test
    void playersCannotSeeOthersProgressAndAuthIsEnforced() throws Exception {
        String alice = register("alice01");
        String bob = register("bob01");
        int pid = JsonPath.read(call(post("/api/cases/1/start"), status().isOk(), alice), "$.progressId");

        call(get("/api/progress/" + pid + "/inventory"), status().isNotFound(), bob);
        call(get("/api/progress/" + pid + "/hints"), status().isNotFound(), bob);
        call(get("/api/progress/" + pid + "/solution"), status().isNotFound(), bob);
        call(json(post("/api/progress/" + pid + "/accuse"), "{\"caseSuspectId\":12}"), status().isNotFound(), bob);
        call(get("/api/progress/" + pid), status().isUnauthorized(), null);

        // 重複註冊、錯誤密碼、Email 登入
        call(json(post("/api/auth/register"),
                "{\"username\":\"alice01\",\"email\":\"other@example.com\",\"password\":\"password123\",\"displayName\":\"A\"}"),
                status().isConflict(), null);
        call(json(post("/api/auth/login"), "{\"username\":\"alice01\",\"password\":\"wrong-password\"}"),
                status().isUnauthorized(), null);
        call(json(post("/api/auth/login"), "{\"username\":\"ALICE01@example.com\",\"password\":\"password123\"}"),
                status().isOk(), null);

        // 密碼以 BCrypt 儲存
        String hash = new JdbcTemplate(dataSource)
                .queryForObject("SELECT password_hash FROM users WHERE username = 'alice01'", String.class);
        assertThat(hash).startsWith("$2").doesNotContain("password123");
        assertNoSecrets(responsesBeforeSolved);
    }

    @Test
    void concurrentAccusationsAreSerialized() throws Exception {
        register("racer01");
        Long userId = new JdbcTemplate(dataSource)
                .queryForObject("SELECT user_id FROM users WHERE username = 'racer01'", Long.class);
        String token = login("racer01");
        int pid = JsonPath.read(call(post("/api/cases/1/start"), status().isOk(), token), "$.progressId");

        int threads = 6;
        ExecutorService pool = Executors.newFixedThreadPool(threads);
        CountDownLatch go = new CountDownLatch(1);
        List<Future<Boolean>> results = new ArrayList<>();
        for (int i = 0; i < threads; i++) {
            Callable<Boolean> task = () -> {
                go.await();
                try {
                    return accusationService.accuse(userId, (long) pid, new AccuseRequest(12L, "race")).correct();
                } catch (Exception e) {
                    return false;
                }
            };
            results.add(pool.submit(task));
        }
        go.countDown();
        int correctCount = 0;
        for (Future<Boolean> f : results) if (f.get()) correctCount++;
        pool.shutdown();

        // 鎖定進度列後，只有第一個成功，其餘看到「已結束」
        assertThat(correctCount).isEqualTo(1);
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM accusations WHERE progress_id = ?", Integer.class, pid))
                .isEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT attempts FROM user_case_progress WHERE progress_id = ?", Integer.class,
                pid)).isEqualTo(1);
    }

    @Test
    void trafficStatsUseWindowAndGroupQueries() throws Exception {
        String stats = call(get("/api/stats/traffic"), status().isOk(), null);
        assertThat(JsonPath.<Integer>read(stats, "$.totalRows")).isEqualTo(3);
        assertThat(JsonPath.<List<Object>>read(stats, "$.byYear[*].year")).containsExactly(2024, 2024, 2025);
        assertThat(JsonPath.<String>read(stats, "$.topCauses[0].cause")).isEqualTo("測試肇因甲");
        assertThat(JsonPath.<Integer>read(stats, "$.topCauses[0].accidents")).isEqualTo(2);
        assertThat(JsonPath.<List<Object>>read(stats, "$.byHour[*].hour")).containsExactly(8, 18);
    }

    // ---------------------------------------------------------------- helpers

    private String register(String username) throws Exception {
        String body = "{\"username\":\"" + username + "\",\"email\":\"" + username + "@example.com\","
                + "\"password\":\"password123\",\"displayName\":\"" + username + " 偵探\"}";
        String res = call(json(post("/api/auth/register"), body), status().isCreated(), null);
        return JsonPath.read(res, "$.token");
    }

    private String login(String username) throws Exception {
        String res = call(json(post("/api/auth/login"),
                "{\"username\":\"" + username + "\",\"password\":\"password123\"}"), status().isOk(), null);
        return JsonPath.read(res, "$.token");
    }

    private static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder b, String body) {
        return b.contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private String call(MockHttpServletRequestBuilder req, ResultMatcher expected, String token) throws Exception {
        if (token != null) req.header("Authorization", "Bearer " + token);
        String body = mvc.perform(req).andExpect(expected).andReturn().getResponse()
                .getContentAsString(StandardCharsets.UTF_8);
        if (!body.contains("\"status\":\"SOLVED\"")) responsesBeforeSolved.add(body);
        return body;
    }

    private static void assertNoSecrets(List<String> bodies) {
        for (String body : bodies) {
            for (String marker : SECRET_MARKERS) {
                assertThat(body).as("回應不可含機密字串 " + marker).doesNotContain(marker);
            }
        }
    }
}
