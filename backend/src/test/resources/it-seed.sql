SET NAMES utf8mb4;
-- 整合測試專用種子資料（只存在於 Testcontainers 暫時資料庫，非公開資料、非正式案件）
-- *_MARKER 字串用來檢查機密內容是否外洩到 API 回應

INSERT INTO cases (case_id, case_code, title, summary, background, location, difficulty, max_score, status) VALUES
 (1, 'IT-001', '測試案件：雨夜畫廊', '畫廊館長在閉館後身亡。', '測試用背景文字。', '測試市', 2, 1000, 'PUBLISHED'),
 (2, 'IT-002', '草稿案件', '尚未發布。', '草稿背景。', NULL, 1, 1000, 'DRAFT');

INSERT INTO suspects (suspect_id, name, age, occupation, personality, public_profile) VALUES
 (1, '嫌疑人甲', 34, '策展人', '冷靜', '公開簡介甲'),
 (2, '嫌疑人乙', 41, '保全', '緊張', '公開簡介乙'),
 (3, '嫌疑人丙', 29, '藝術家', '熱情', '公開簡介丙'),
 (4, '嫌疑人丁', 52, '收藏家', '傲慢', '公開簡介丁');

INSERT INTO case_suspects (case_suspect_id, case_id, suspect_id, relation_to_victim, public_alibi, secret_notes, ai_persona_prompt, display_order) VALUES
 (11, 1, 1, '同事', '在辦公室加班', 'SECRET_NOTE_MARKER_11', 'PERSONA_MARKER_11', 1),
 (12, 1, 2, '員工', '在警衛室', 'SECRET_NOTE_MARKER_12', 'PERSONA_MARKER_12', 2),
 (13, 1, 3, '合作藝術家', '在家', 'SECRET_NOTE_MARKER_13', 'PERSONA_MARKER_13', 3),
 (14, 1, 4, '買家', '在餐廳', 'SECRET_NOTE_MARKER_14', 'PERSONA_MARKER_14', 4);

INSERT INTO evidence (evidence_id, name, category, description) VALUES
 (1, '沾泥鞋印', 'FORENSIC', '大廳地板上的鞋印。'),
 (2, '破碎相框', 'PHYSICAL', '大廳的相框。'),
 (3, '監視器紀錄', 'DIGITAL', '辦公室監視器畫面。'),
 (4, '值班表', 'DOCUMENT', '當晚值班表。');

INSERT INTO case_evidence (case_evidence_id, case_id, evidence_id, found_location, related_case_suspect_id, is_key_evidence, is_red_herring, points, display_order) VALUES
 (101, 1, 1, '畫廊大廳', 12, TRUE,  FALSE, 200, 1),
 (102, 1, 2, '畫廊大廳', NULL, FALSE, TRUE,  0,   2),
 (103, 1, 3, '辦公室',   12, TRUE,  FALSE, 150, 3),
 (104, 1, 4, '辦公室',   NULL, FALSE, FALSE, 0,  4);

INSERT INTO clues (clue_id, content, clue_type) VALUES
 (1, '提示一：先看看大廳地板。', 'HINT'),
 (2, '提示二：監視器時間有缺口。', 'CONTRADICTION');

INSERT INTO case_clues (case_clue_id, case_id, clue_id, required_case_evidence_id, hint_level, unlock_order) VALUES
 (201, 1, 1, NULL, 1, 1),
 (202, 1, 2, 103,  2, 2);

INSERT INTO case_solutions (case_id, murderer_case_suspect_id, motive, method, explanation) VALUES
 (1, 12, 'MOTIVE_MARKER', 'METHOD_MARKER', 'EXPLANATION_MARKER');

-- 交通統計查詢測試用（標示為測試資料，絕非公開資料匯入）
INSERT INTO data_import_batches (batch_id, dataset_name, source_url, license_name, source_file, file_sha256, rows_read, rows_inserted, status) VALUES
 (1, 'TEST FIXTURE ONLY', 'test-fixture', 'n/a', 'it-seed.sql', REPEAT('0', 64), 3, 3, 'SUCCESS');

INSERT INTO open_traffic_accidents (batch_id, accident_class, record_hash, occurred_at, county, death_count, injury_count, primary_cause) VALUES
 (1, 'A1', REPEAT('a', 64), '2024-01-05 08:30:00', '測試縣', 1, 0, '測試肇因甲'),
 (1, 'A2', REPEAT('b', 64), '2024-02-10 18:15:00', '測試縣', 0, 2, '測試肇因甲'),
 (1, 'A2', REPEAT('c', 64), '2025-03-01 18:45:00', '測試市', 0, 1, '測試肇因乙');
