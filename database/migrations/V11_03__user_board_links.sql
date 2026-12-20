-- Phase 11（2026-12-20）：線索牆紅線。已建立的資料庫執行本檔；新資料庫直接用 schema.sql（已包含）。
CREATE TABLE user_board_links (
  progress_id      BIGINT UNSIGNED NOT NULL,
  case_evidence_id BIGINT UNSIGNED NOT NULL,
  case_suspect_id  BIGINT UNSIGNED NOT NULL,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (progress_id, case_evidence_id, case_suspect_id),
  KEY idx_ubl_suspect (case_suspect_id),
  -- 參照 user_evidence：只有「玩家已取得」的證據才能連線
  CONSTRAINT fk_ubl_evidence FOREIGN KEY (progress_id, case_evidence_id)
    REFERENCES user_evidence(progress_id, case_evidence_id) ON DELETE CASCADE,
  CONSTRAINT fk_ubl_suspect  FOREIGN KEY (case_suspect_id) REFERENCES case_suspects(case_suspect_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
