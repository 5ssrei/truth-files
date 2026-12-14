package com.truthfiles.repository;

import com.truthfiles.dto.CaseLeaderboardEntryDto;
import com.truthfiles.dto.LeaderboardEntryDto;
import java.sql.Timestamp;
import java.util.List;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Repository;

/** 排行榜使用 MySQL 8 視窗函式 RANK()，以原生 SQL 實作（對應 queries.sql #7、#8）。 */
@Repository
public class LeaderboardRepository {

    private final NamedParameterJdbcTemplate jdbc;

    public LeaderboardRepository(NamedParameterJdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<LeaderboardEntryDto> global(int limit) {
        String sql = """
                SELECT u.user_id, u.display_name,
                       SUM(p.score)      AS total_score,
                       COUNT(*)          AS cases_solved,
                       SUM(p.hints_used) AS total_hints,
                       RANK() OVER (ORDER BY SUM(p.score) DESC, SUM(p.hints_used) ASC) AS rank_no
                FROM user_case_progress p
                JOIN users u ON u.user_id = p.user_id
                WHERE p.status = 'SOLVED'
                GROUP BY u.user_id, u.display_name
                ORDER BY rank_no, u.user_id
                LIMIT :limit
                """;
        return jdbc.query(sql, new MapSqlParameterSource("limit", limit), (rs, i) -> new LeaderboardEntryDto(
                rs.getLong("rank_no"), rs.getLong("user_id"), rs.getString("display_name"),
                rs.getLong("total_score"), rs.getLong("cases_solved"), rs.getLong("total_hints")));
    }

    public List<CaseLeaderboardEntryDto> forCase(long caseId, int limit) {
        String sql = """
                SELECT u.display_name, p.score, p.hints_used, p.completed_at,
                       RANK() OVER (ORDER BY p.score DESC, p.hints_used ASC, p.completed_at ASC) AS rank_no
                FROM user_case_progress p
                JOIN users u ON u.user_id = p.user_id
                WHERE p.case_id = :caseId AND p.status = 'SOLVED'
                ORDER BY rank_no, p.progress_id
                LIMIT :limit
                """;
        var params = new MapSqlParameterSource().addValue("caseId", caseId).addValue("limit", limit);
        return jdbc.query(sql, params, (rs, i) -> {
            Timestamp completed = rs.getTimestamp("completed_at");
            return new CaseLeaderboardEntryDto(rs.getLong("rank_no"), rs.getString("display_name"),
                    rs.getInt("score"), rs.getInt("hints_used"),
                    completed == null ? null : completed.toLocalDateTime());
        });
    }
}
