-- Phase 9（2026-12-15）：警政資料庫查證任務。已建立的資料庫執行本檔；新資料庫直接用 schema.sql（已包含）。
ALTER TABLE case_evidence
  ADD COLUMN obtained_by ENUM('INVESTIGATE','DATA_CHECK') NOT NULL DEFAULT 'INVESTIGATE'
    COMMENT 'INVESTIGATE＝搜查地點取得；DATA_CHECK＝完成警政資料庫查證後解鎖' AFTER display_order;

ALTER TABLE investigation_logs
  MODIFY action_type ENUM('VISIT_LOCATION','COLLECT_EVIDENCE','TALK_SUSPECT','ANALYZE_EVIDENCE','REQUEST_HINT','ACCUSE',
                          'POLICE_DB_QUERY','DATA_CHECK') NOT NULL;

CREATE TABLE case_data_checks (
  case_data_check_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  case_id                 BIGINT UNSIGNED NOT NULL,
  check_order             TINYINT UNSIGNED NOT NULL,
  title                   VARCHAR(100) NOT NULL,
  question                VARCHAR(500) NOT NULL,
  answer_type             ENUM('INTEGER','PERCENT','CATEGORY') NOT NULL,
  query_spec              JSON NOT NULL,
  tolerance               DECIMAL(6,2) NOT NULL DEFAULT 0,
  unlock_case_evidence_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (case_data_check_id),
  UNIQUE KEY uk_cdc_order (case_id, check_order),
  UNIQUE KEY uk_cdc_unlock (unlock_case_evidence_id),
  CONSTRAINT fk_cdc_case   FOREIGN KEY (case_id) REFERENCES cases(case_id) ON DELETE CASCADE,
  CONSTRAINT fk_cdc_unlock FOREIGN KEY (unlock_case_evidence_id) REFERENCES case_evidence(case_evidence_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE user_data_checks (
  progress_id        BIGINT UNSIGNED NOT NULL,
  case_data_check_id BIGINT UNSIGNED NOT NULL,
  attempts           SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  solved_answer      VARCHAR(150) NULL COMMENT '答對當下即時算出的答案（顯示用）',
  solved_at          DATETIME NULL,
  PRIMARY KEY (progress_id, case_data_check_id),
  KEY idx_udc_check (case_data_check_id),
  CONSTRAINT fk_udc_progress FOREIGN KEY (progress_id)        REFERENCES user_case_progress(progress_id) ON DELETE CASCADE,
  CONSTRAINT fk_udc_check    FOREIGN KEY (case_data_check_id) REFERENCES case_data_checks(case_data_check_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE open_traffic_accidents
  ADD INDEX idx_oa_weather_year (weather, occurred_year),
  ADD INDEX idx_oa_class_year_cause (accident_class, occurred_year, primary_cause),
  ALGORITHM=INPLACE, LOCK=NONE;
ANALYZE TABLE open_traffic_accidents;
