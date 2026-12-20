package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.truthfiles.service.ScoringService;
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

/** 排行榜示範資料：分數符合計分規則、可重複執行、可完整移除、不影響真實玩家。 */
@AutoConfigureMockMvc
class DemoLeaderboardIT extends MySqlIntegrationTest {

    private static final int DEMO_PLAYERS = 46;

    @Autowired MockMvc mvc;
    @Autowired ScoringService scoring;
    private JdbcTemplate jdbc;

    @Override
    protected Resource seedScript() {
        return new FileSystemResource(Path.of("..", "database", "seed_tf001.sql"));
    }

    @BeforeEach
    void seedRealPlayers() throws Exception {
        jdbc = new JdbcTemplate(dataSource);
        run("seed_tf002.sql");
        // 真實玩家：一位破案、一位進行中；帳號剛好以 demo_ 開頭也不能被移除
        jdbc.update("INSERT INTO users (username, email, password_hash, display_name) VALUES "
                + "('real1', 'r1@example.com', 'x', '真玩家一'), ('demo_fan', 'r2@example.com', 'x', '真玩家二')");
        jdbc.update("INSERT INTO user_case_progress (user_id, case_id, status, score, attempts, completed_at) "
                + "SELECT user_id, (SELECT case_id FROM cases WHERE case_code = 'TF-001'), 'SOLVED', 1000, 1, NOW() "
                + "FROM users WHERE username = 'real1'");
        jdbc.update("INSERT INTO user_case_progress (user_id, case_id) "
                + "SELECT user_id, (SELECT case_id FROM cases WHERE case_code = 'TF-002') FROM users WHERE username = 'demo_fan'");
        run("demo_leaderboard.sql");
    }

    @Test
    void everyDemoScoreFollowsTheScoringRules() {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT c.case_code, c.max_score, g.*,
                  (SELECT COALESCE(SUM(ce.points), 0) FROM user_evidence e JOIN case_evidence ce USING (case_evidence_id)
                    WHERE e.progress_id = g.progress_id AND ce.is_key_evidence) AS pts,
                  (SELECT COUNT(*) FROM accusations a WHERE a.progress_id = g.progress_id AND NOT a.is_correct) AS wrongs,
                  (SELECT COUNT(*) FROM accusations a WHERE a.progress_id = g.progress_id AND a.is_correct
                     AND a.score_awarded = g.score) AS rights,
                  (SELECT COUNT(*) FROM investigation_logs l WHERE l.progress_id = g.progress_id
                     AND l.action_type = 'REQUEST_HINT') AS hint_logs,
                  (SELECT COUNT(*) FROM case_data_checks k WHERE k.case_id = g.case_id) AS checks_total,
                  (SELECT COUNT(*) FROM user_data_checks d WHERE d.progress_id = g.progress_id AND d.solved_at IS NOT NULL) AS checks_done
                FROM user_case_progress g JOIN users u USING (user_id) JOIN cases c USING (case_id) WHERE u.is_demo""");
        assertThat(rows).hasSizeGreaterThanOrEqualTo(DEMO_PLAYERS);
        for (Map<String, Object> r : rows) {
            int score = num(r, "score");
            assertThat(r.get("status")).isEqualTo("SOLVED");
            assertThat(num(r, "hints_used")).isEqualTo(num(r, "hint_logs"));
            assertThat(num(r, "attempts")).isEqualTo(num(r, "wrongs") + 1).isBetween(1, scoring.maxAttempts());
            assertThat(num(r, "rights")).isEqualTo(1);
            assertThat(num(r, "checks_done")).isEqualTo(num(r, "checks_total"));
            assertThat(score).as("與後端 ScoringService 相同").isEqualTo(
                    scoring.score(num(r, "max_score"), num(r, "pts"), num(r, "hints_used"), num(r, "wrongs")));
            assertThat(score).isPositive().isLessThanOrEqualTo("TF-001".equals(r.get("case_code")) ? 850 : 1000);
        }
        assertThat(rows).extracting(r -> r.get("case_code")).contains("TF-001", "TF-002");
    }

    @Test
    void leaderboardMixesDemoAndRealPlayersAndDemoCannotLogIn() throws Exception {
        String board = mvc.perform(get("/api/leaderboard?limit=100")).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8);
        assertThat((List<Object>) JsonPath.read(board, "$")).hasSize(DEMO_PLAYERS + 1);
        assertThat((List<String>) JsonPath.read(board, "$[*].displayName")).contains("真玩家一").doesNotHaveDuplicates();
        for (String password : List.of("DEMO-ACCOUNT-LOGIN-DISABLED", "password123")) {
            mvc.perform(post("/api/auth/login").contentType(MediaType.APPLICATION_JSON)
                    .content("{\"username\":\"demo_01\",\"password\":\"" + password + "\"}")).andExpect(status().isUnauthorized());
        }
    }

    @Test
    void rerunDoesNotDuplicateAndRemoveLeavesOnlyRealPlayers() throws Exception {
        run("demo_leaderboard.sql");
        assertThat(count("users WHERE is_demo")).isEqualTo(DEMO_PLAYERS);

        run("demo_leaderboard_remove.sql");
        assertThat(jdbc.queryForList("SELECT username FROM users ORDER BY username", String.class))
                .containsExactly("demo_fan", "real1");
        assertThat(count("user_case_progress")).isEqualTo(2);
        for (String t : List.of("user_evidence", "user_data_checks", "accusations", "investigation_logs")) {
            assertThat(count(t)).as(t).isZero();
        }
        assertThat(jdbc.queryForObject("SELECT score FROM user_case_progress WHERE status = 'SOLVED'", Integer.class)).isEqualTo(1000);
    }

    private int count(String fromWhere) {
        return jdbc.queryForObject("SELECT COUNT(*) FROM " + fromWhere, Integer.class);
    }

    private static int num(Map<String, Object> row, String key) {
        return ((Number) row.get(key)).intValue();
    }

    private void run(String file) throws Exception {
        try (Connection c = dataSource.getConnection()) {
            ScriptUtils.executeSqlScript(c, new FileSystemResource(Path.of("..", "database", file)));
        }
    }
}
