package com.truthfiles.it;

import static org.assertj.core.api.Assertions.assertThat;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ScriptUtils;

/** database/schema.sql 與 queries.sql 在真實 MySQL 8 上的驗證。 */
class SchemaIT extends MySqlIntegrationTest {

    @Test
    void schemaCreatesAll19Tables() {
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        Integer tables = jdbc.queryForObject(
                "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE()", Integer.class);
        assertThat(tables).isEqualTo(19); // Phase 9 新增 case_data_checks、user_data_checks
        String version = jdbc.queryForObject("SELECT VERSION()", String.class);
        assertThat(version).startsWith("8.");
    }

    @Test
    void generatedColumnsAndChecksWork() {
        JdbcTemplate jdbc = new JdbcTemplate(dataSource);
        assertThat(jdbc.queryForList(
                "SELECT occurred_year, occurred_hour FROM open_traffic_accidents ORDER BY accident_id LIMIT 1"))
                .first().satisfies(r -> {
                    assertThat(((Number) r.get("occurred_year")).intValue()).isEqualTo(2024);
                    assertThat(((Number) r.get("occurred_hour")).intValue()).isEqualTo(8);
                });
        // CHECK (difficulty BETWEEN 1 AND 5) 必須擋下
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> jdbc.update(
                "INSERT INTO cases (case_code, title, summary, background, difficulty) VALUES ('X','x','x','x',9)"))
                .hasMessageContaining("chk_cases_difficulty");
    }

    @Test
    void wholeQueriesFileRunsWithParameters() throws Exception {
        try (Connection c = dataSource.getConnection(); Statement st = c.createStatement()) {
            st.execute("INSERT INTO users (user_id, username, email, password_hash, display_name) "
                    + "VALUES (900, 'sqlcheck', 'sqlcheck@example.com', 'x', 'SQL Check')");
            st.execute("INSERT INTO user_case_progress (progress_id, user_id, case_id, hints_used) VALUES (900, 900, 1, 1)");
            st.execute("INSERT INTO user_evidence (progress_id, case_evidence_id) VALUES (900, 101)");
            st.execute("SET @case_id = 1, @location = '畫廊大廳', @progress_id = 900, @user_id = 900, "
                    + "@accused_case_suspect_id = 12, @reasoning = 'queries.sql check'");

            ScriptUtils.executeSqlScript(c, new FileSystemResource(QUERIES));

            // queries.sql #20 的 Transaction：正確指認 → 500 + 200(關鍵證據) − 50×1(提示) = 650
            try (ResultSet rs = st.executeQuery(
                    "SELECT status, score, attempts FROM user_case_progress WHERE progress_id = 900")) {
                assertThat(rs.next()).isTrue();
                assertThat(rs.getString("status")).isEqualTo("SOLVED");
                assertThat(rs.getInt("score")).isEqualTo(650);
                assertThat(rs.getInt("attempts")).isEqualTo(1);
            }
            try (ResultSet rs = st.executeQuery("SELECT COUNT(*) FROM accusations WHERE progress_id = 900")) {
                rs.next();
                assertThat(rs.getInt(1)).isEqualTo(1);
            }
        }
    }
}
