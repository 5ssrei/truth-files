package com.truthfiles.repository;

import com.truthfiles.dto.BoardLinkDto;
import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/** 線索牆紅線（user_board_links）。只有三欄主鍵，沒有其他狀態，所以直接用 SQL。 */
@Repository
public class BoardLinkRepository {

    private final JdbcTemplate jdbc;

    public BoardLinkRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<BoardLinkDto> findByProgressId(long progressId) {
        return jdbc.query("""
                SELECT case_evidence_id, case_suspect_id FROM user_board_links
                WHERE progress_id = ? ORDER BY created_at, case_evidence_id, case_suspect_id""",
                (rs, i) -> new BoardLinkDto(rs.getLong(1), rs.getLong(2)), progressId);
    }

    /** 已存在時不變。 */
    public void add(long progressId, long caseEvidenceId, long caseSuspectId) {
        jdbc.update("""
                INSERT INTO user_board_links (progress_id, case_evidence_id, case_suspect_id) VALUES (?, ?, ?)
                ON DUPLICATE KEY UPDATE case_suspect_id = case_suspect_id""", progressId, caseEvidenceId, caseSuspectId);
    }

    public void remove(long progressId, long caseEvidenceId, long caseSuspectId) {
        jdbc.update("DELETE FROM user_board_links WHERE progress_id = ? AND case_evidence_id = ? AND case_suspect_id = ?",
                progressId, caseEvidenceId, caseSuspectId);
    }
}
