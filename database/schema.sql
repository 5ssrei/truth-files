-- Truth Files – AI Detective
-- MySQL 8.0 / InnoDB / utf8mb4
-- 使用方式：mysql -u root -p truth_files < database/schema.sql

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS open_traffic_accidents;
DROP TABLE IF EXISTS data_import_batches;
DROP TABLE IF EXISTS accusations;
DROP TABLE IF EXISTS user_data_checks;
DROP TABLE IF EXISTS case_data_checks;
DROP TABLE IF EXISTS dialogue_messages;
DROP TABLE IF EXISTS dialogue_sessions;
DROP TABLE IF EXISTS investigation_logs;
DROP TABLE IF EXISTS user_board_links;
DROP TABLE IF EXISTS user_evidence;
DROP TABLE IF EXISTS user_case_progress;
DROP TABLE IF EXISTS case_solutions;
DROP TABLE IF EXISTS case_clues;
DROP TABLE IF EXISTS clues;
DROP TABLE IF EXISTS case_evidence;
DROP TABLE IF EXISTS evidence;
DROP TABLE IF EXISTS case_suspects;
DROP TABLE IF EXISTS suspects;
DROP TABLE IF EXISTS cases;
DROP TABLE IF EXISTS users;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------
-- 會員
-- ---------------------------------------------------------------
CREATE TABLE users (
  user_id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  username       VARCHAR(50)  NOT NULL,
  email          VARCHAR(120) NOT NULL,
  password_hash  VARCHAR(100) NOT NULL COMMENT 'BCrypt',
  display_name   VARCHAR(50)  NOT NULL,
  role           ENUM('PLAYER','ADMIN') NOT NULL DEFAULT 'PLAYER',
  is_demo        BOOLEAN NOT NULL DEFAULT FALSE COMMENT 'TRUE＝示範玩家（database/demo_leaderboard.sql 建立，不是真人，無法登入）',
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_login_at  DATETIME NULL,
  PRIMARY KEY (user_id),
  UNIQUE KEY uk_users_username (username),
  UNIQUE KEY uk_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------
-- 案件
-- ---------------------------------------------------------------
CREATE TABLE cases (
  case_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  case_code   VARCHAR(30)  NOT NULL,
  title       VARCHAR(100) NOT NULL,
  summary     VARCHAR(500) NOT NULL,
  background  TEXT NOT NULL,
  location    VARCHAR(100) NULL,
  difficulty  TINYINT UNSIGNED NOT NULL DEFAULT 1,
  max_score   INT UNSIGNED NOT NULL DEFAULT 1000,
  status      ENUM('DRAFT','PUBLISHED','ARCHIVED','LOCKED') NOT NULL DEFAULT 'DRAFT'
              COMMENT 'LOCKED＝封存檔案：列表只顯示公開資訊，不能開案',
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (case_id),
  UNIQUE KEY uk_cases_code (case_code),
  KEY idx_cases_status_diff (status, difficulty),
  CONSTRAINT chk_cases_difficulty CHECK (difficulty BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 嫌疑犯角色主檔（可跨案件重複使用）
CREATE TABLE suspects (
  suspect_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name           VARCHAR(50) NOT NULL,
  age            TINYINT UNSIGNED NULL,
  occupation     VARCHAR(80) NULL,
  personality    VARCHAR(200) NULL,
  public_profile VARCHAR(500) NULL,
  avatar_url     VARCHAR(255) NULL,
  PRIMARY KEY (suspect_id),
  KEY idx_suspects_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 案件與嫌疑犯（關聯表，含案件專屬設定）
CREATE TABLE case_suspects (
  case_suspect_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  case_id            BIGINT UNSIGNED NOT NULL,
  suspect_id         BIGINT UNSIGNED NOT NULL,
  relation_to_victim VARCHAR(100) NULL,
  public_alibi       VARCHAR(500) NULL COMMENT '可公開的不在場說詞',
  secret_notes       TEXT NULL COMMENT '機密：真實情況，僅後端與 AI prompt 使用，不回傳 API',
  ai_persona_prompt  TEXT NULL COMMENT '機密：AI 角色設定',
  display_order      TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (case_suspect_id),
  UNIQUE KEY uk_case_suspect (case_id, suspect_id),
  KEY idx_cs_suspect (suspect_id),
  CONSTRAINT fk_cs_case    FOREIGN KEY (case_id)    REFERENCES cases(case_id)       ON DELETE CASCADE,
  CONSTRAINT fk_cs_suspect FOREIGN KEY (suspect_id) REFERENCES suspects(suspect_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 證據主檔
CREATE TABLE evidence (
  evidence_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(100) NOT NULL,
  category    ENUM('PHYSICAL','DOCUMENT','DIGITAL','TESTIMONY','FORENSIC') NOT NULL DEFAULT 'PHYSICAL',
  description VARCHAR(1000) NOT NULL,
  image_url   VARCHAR(255) NULL,
  PRIMARY KEY (evidence_id),
  KEY idx_evidence_category (category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 案件與證據
CREATE TABLE case_evidence (
  case_evidence_id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  case_id                 BIGINT UNSIGNED NOT NULL,
  evidence_id             BIGINT UNSIGNED NOT NULL,
  found_location          VARCHAR(100) NOT NULL COMMENT '現場調查地點',
  related_case_suspect_id BIGINT UNSIGNED NULL,
  is_key_evidence         BOOLEAN NOT NULL DEFAULT FALSE,
  is_red_herring          BOOLEAN NOT NULL DEFAULT FALSE COMMENT '干擾證據',
  points                  INT UNSIGNED NOT NULL DEFAULT 0,
  display_order           TINYINT UNSIGNED NOT NULL DEFAULT 0,
  obtained_by             ENUM('INVESTIGATE','DATA_CHECK') NOT NULL DEFAULT 'INVESTIGATE'
                          COMMENT 'INVESTIGATE＝搜查地點取得；DATA_CHECK＝完成警政資料庫查證後解鎖',
  PRIMARY KEY (case_evidence_id),
  UNIQUE KEY uk_case_evidence (case_id, evidence_id),
  KEY idx_ce_location (case_id, found_location),
  KEY idx_ce_evidence (evidence_id),
  KEY idx_ce_suspect (related_case_suspect_id),
  CONSTRAINT fk_ce_case     FOREIGN KEY (case_id)     REFERENCES cases(case_id)       ON DELETE CASCADE,
  CONSTRAINT fk_ce_evidence FOREIGN KEY (evidence_id) REFERENCES evidence(evidence_id) ON DELETE RESTRICT,
  CONSTRAINT fk_ce_suspect  FOREIGN KEY (related_case_suspect_id) REFERENCES case_suspects(case_suspect_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 線索主檔（偵探提示來源）
CREATE TABLE clues (
  clue_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  content   VARCHAR(500) NOT NULL,
  clue_type ENUM('HINT','CONTRADICTION','TIMELINE','MOTIVE') NOT NULL DEFAULT 'HINT',
  PRIMARY KEY (clue_id),
  KEY idx_clues_type (clue_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 案件與線索
CREATE TABLE case_clues (
  case_clue_id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  case_id                       BIGINT UNSIGNED NOT NULL,
  clue_id                       BIGINT UNSIGNED NOT NULL,
  required_case_evidence_id     BIGINT UNSIGNED NULL COMMENT '取得此證據後才解鎖',
  hint_level                    TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT '1 模糊 ~ 3 明確',
  unlock_order                  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (case_clue_id),
  UNIQUE KEY uk_case_clue (case_id, clue_id),
  KEY idx_cc_clue (clue_id),
  KEY idx_cc_required (required_case_evidence_id),
  CONSTRAINT fk_cc_case     FOREIGN KEY (case_id) REFERENCES cases(case_id) ON DELETE CASCADE,
  CONSTRAINT fk_cc_clue     FOREIGN KEY (clue_id) REFERENCES clues(clue_id) ON DELETE RESTRICT,
  CONSTRAINT fk_cc_required FOREIGN KEY (required_case_evidence_id) REFERENCES case_evidence(case_evidence_id) ON DELETE SET NULL,
  CONSTRAINT chk_cc_level CHECK (hint_level BETWEEN 1 AND 3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 標準答案（機密，只有後端可讀）
CREATE TABLE case_solutions (
  solution_id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  case_id                  BIGINT UNSIGNED NOT NULL,
  murderer_case_suspect_id BIGINT UNSIGNED NOT NULL,
  motive                   VARCHAR(500) NOT NULL,
  method                   VARCHAR(500) NOT NULL,
  explanation              TEXT NOT NULL COMMENT '破案後才顯示',
  PRIMARY KEY (solution_id),
  UNIQUE KEY uk_solution_case (case_id),
  KEY idx_solution_suspect (murderer_case_suspect_id),
  CONSTRAINT fk_sol_case    FOREIGN KEY (case_id) REFERENCES cases(case_id) ON DELETE CASCADE,
  CONSTRAINT fk_sol_suspect FOREIGN KEY (murderer_case_suspect_id) REFERENCES case_suspects(case_suspect_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------
-- 玩家進度與紀錄
-- ---------------------------------------------------------------
CREATE TABLE user_case_progress (
  progress_id  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id      BIGINT UNSIGNED NOT NULL,
  case_id      BIGINT UNSIGNED NOT NULL,
  status       ENUM('IN_PROGRESS','SOLVED','FAILED') NOT NULL DEFAULT 'IN_PROGRESS',
  score        INT NOT NULL DEFAULT 0,
  hints_used   INT UNSIGNED NOT NULL DEFAULT 0,
  attempts     INT UNSIGNED NOT NULL DEFAULT 0,
  started_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  completed_at DATETIME NULL,
  PRIMARY KEY (progress_id),
  UNIQUE KEY uk_progress_user_case (user_id, case_id),
  KEY idx_progress_case_status_score (case_id, status, score),
  KEY idx_progress_status_score (status, score),
  CONSTRAINT fk_prog_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_prog_case FOREIGN KEY (case_id) REFERENCES cases(case_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 玩家證據背包（額外資料表，Case_Evidence 為案件設定，此表為玩家取得紀錄）
CREATE TABLE user_evidence (
  user_evidence_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  progress_id      BIGINT UNSIGNED NOT NULL,
  case_evidence_id BIGINT UNSIGNED NOT NULL,
  collected_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ai_analysis      TEXT NULL COMMENT '最近一次 AI 分析結果快取',
  PRIMARY KEY (user_evidence_id),
  UNIQUE KEY uk_user_evidence (progress_id, case_evidence_id),
  KEY idx_ue_case_evidence (case_evidence_id),
  CONSTRAINT fk_ue_progress FOREIGN KEY (progress_id)      REFERENCES user_case_progress(progress_id) ON DELETE CASCADE,
  CONSTRAINT fk_ue_ce       FOREIGN KEY (case_evidence_id) REFERENCES case_evidence(case_evidence_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 線索牆紅線（Phase 11）：玩家自己的推理連線，一張證據可連多位嫌疑犯，不影響計分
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

-- 警政資料庫查證任務（Phase 9）：答案不存在資料庫，送出時依 query_spec 即時從 open_traffic_accidents 計算。
-- query_spec 為機密（不回傳 API），格式見 docs/cases/TF-002.md。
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

-- 玩家的查證進度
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

CREATE TABLE investigation_logs (
  log_id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  progress_id      BIGINT UNSIGNED NOT NULL,
  action_type      ENUM('VISIT_LOCATION','COLLECT_EVIDENCE','TALK_SUSPECT','ANALYZE_EVIDENCE','REQUEST_HINT','ACCUSE',
                        'POLICE_DB_QUERY','DATA_CHECK') NOT NULL,
  case_evidence_id BIGINT UNSIGNED NULL,
  case_suspect_id  BIGINT UNSIGNED NULL,
  detail           VARCHAR(500) NULL,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (log_id),
  KEY idx_log_progress_time (progress_id, created_at),
  KEY idx_log_action (action_type),
  KEY idx_log_ce (case_evidence_id),
  KEY idx_log_cs (case_suspect_id),
  CONSTRAINT fk_log_progress FOREIGN KEY (progress_id)      REFERENCES user_case_progress(progress_id) ON DELETE CASCADE,
  CONSTRAINT fk_log_ce       FOREIGN KEY (case_evidence_id) REFERENCES case_evidence(case_evidence_id) ON DELETE SET NULL,
  CONSTRAINT fk_log_cs       FOREIGN KEY (case_suspect_id)  REFERENCES case_suspects(case_suspect_id)  ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------
-- AI 對話
-- ---------------------------------------------------------------
CREATE TABLE dialogue_sessions (
  session_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  progress_id     BIGINT UNSIGNED NOT NULL,
  case_suspect_id BIGINT UNSIGNED NOT NULL,
  message_count   INT UNSIGNED NOT NULL DEFAULT 0,
  started_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ended_at        DATETIME NULL,
  PRIMARY KEY (session_id),
  UNIQUE KEY uk_session_progress_suspect (progress_id, case_suspect_id),
  KEY idx_ds_suspect (case_suspect_id),
  CONSTRAINT fk_ds_progress FOREIGN KEY (progress_id)     REFERENCES user_case_progress(progress_id) ON DELETE CASCADE,
  CONSTRAINT fk_ds_suspect  FOREIGN KEY (case_suspect_id) REFERENCES case_suspects(case_suspect_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE dialogue_messages (
  message_id  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  session_id  BIGINT UNSIGNED NOT NULL,
  sender      ENUM('PLAYER','SUSPECT','SYSTEM') NOT NULL,
  content     TEXT NOT NULL,
  tokens_used INT UNSIGNED NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (message_id),
  KEY idx_dm_session_time (session_id, created_at),
  CONSTRAINT fk_dm_session FOREIGN KEY (session_id) REFERENCES dialogue_sessions(session_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 指認
CREATE TABLE accusations (
  accusation_id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  progress_id             BIGINT UNSIGNED NOT NULL,
  accused_case_suspect_id BIGINT UNSIGNED NOT NULL,
  reasoning               VARCHAR(1000) NULL,
  is_correct              BOOLEAN NOT NULL,
  score_awarded           INT NOT NULL DEFAULT 0,
  created_at              DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (accusation_id),
  KEY idx_acc_progress (progress_id),
  KEY idx_acc_suspect (accused_case_suspect_id),
  CONSTRAINT fk_acc_progress FOREIGN KEY (progress_id) REFERENCES user_case_progress(progress_id) ON DELETE CASCADE,
  CONSTRAINT fk_acc_suspect  FOREIGN KEY (accused_case_suspect_id) REFERENCES case_suspects(case_suspect_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------
-- 公開資料
-- ---------------------------------------------------------------
CREATE TABLE data_import_batches (
  batch_id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  dataset_name    VARCHAR(150) NOT NULL,
  source_agency   VARCHAR(100) NOT NULL DEFAULT '內政部警政署',
  source_url      VARCHAR(500) NOT NULL,
  license_name    VARCHAR(150) NOT NULL COMMENT '例如：政府資料開放授權條款－第1版',
  license_url     VARCHAR(500) NULL,
  source_file     VARCHAR(255) NOT NULL,
  file_sha256     CHAR(64) NOT NULL,
  rows_read       INT UNSIGNED NOT NULL DEFAULT 0,
  rows_inserted   INT UNSIGNED NOT NULL DEFAULT 0,
  rows_duplicate  INT UNSIGNED NOT NULL DEFAULT 0,
  rows_rejected   INT UNSIGNED NOT NULL DEFAULT 0,
  status          ENUM('RUNNING','SUCCESS','FAILED') NOT NULL DEFAULT 'RUNNING',
  started_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  finished_at     DATETIME NULL,
  notes           VARCHAR(1000) NULL,
  PRIMARY KEY (batch_id),
  UNIQUE KEY uk_batch_file (file_sha256),
  KEY idx_batch_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 欄位依警政署 A1/A2 公開欄位規劃，下載實際檔案後再確認並微調
CREATE TABLE open_traffic_accidents (
  accident_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  batch_id         BIGINT UNSIGNED NOT NULL,
  accident_class   ENUM('A1','A2') NOT NULL,
  source_row_no    INT UNSIGNED NULL COMMENT '原始檔列號',
  source_record_id VARCHAR(100) NULL COMMENT '原始識別資訊（若來源有提供）',
  record_hash      CHAR(64) NOT NULL COMMENT '關鍵欄位 SHA-256，用於去重',
  occurred_at      DATETIME NOT NULL,
  occurred_year    SMALLINT UNSIGNED GENERATED ALWAYS AS (YEAR(occurred_at)) STORED,
  occurred_hour    TINYINT UNSIGNED GENERATED ALWAYS AS (HOUR(occurred_at)) STORED,
  county           VARCHAR(20) NULL,
  district         VARCHAR(30) NULL,
  location_text    VARCHAR(255) NULL,
  latitude         DECIMAL(9,6) NULL,
  longitude        DECIMAL(9,6) NULL,
  death_count      SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  injury_count     SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  weather          VARCHAR(30) NULL,
  light            VARCHAR(30) NULL,
  road_type        VARCHAR(50) NULL,
  accident_type    VARCHAR(80) NULL,
  primary_cause    VARCHAR(120) NULL,
  PRIMARY KEY (accident_id),
  UNIQUE KEY uk_oa_hash (record_hash),
  KEY idx_oa_batch (batch_id),
  KEY idx_oa_time (occurred_at),
  -- 覆蓋索引（Phase 8）：統計查詢只讀索引、不回表（queries.sql #14、#15）
  KEY idx_oa_year_class (occurred_year, accident_class, death_count, injury_count),
  KEY idx_oa_county_year (county, occurred_year, death_count, injury_count),
  KEY idx_oa_cause (primary_cause),
  KEY idx_oa_hour (occurred_hour),
  -- 警政資料庫查證（Phase 9）：天候比例、A1 肇因排名
  KEY idx_oa_weather_year (weather, occurred_year),
  KEY idx_oa_class_year_cause (accident_class, occurred_year, primary_cause),
  CONSTRAINT fk_oa_batch FOREIGN KEY (batch_id) REFERENCES data_import_batches(batch_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
