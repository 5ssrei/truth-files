-- Truth Files – 排行榜示範資料（46 位示範玩家，不是真人）
-- 用途：讓排行榜在展示時有足夠的名次。報告與 README 已註明「排行榜含示範資料」。
-- 辨識：users.is_demo = TRUE，帳號為 demo_01～demo_46；密碼不是有效的雜湊值，任何密碼都無法登入。
-- 執行：deploy\demo-data.ps1；移除：deploy\demo-data.ps1 -Remove（只刪 is_demo = TRUE 的帳號）。
-- 重複執行會先移除舊的示範玩家再重建，不會產生重複資料。真實玩家與交通事故資料完全不會被更動。
--
-- 分數不是直接填的：先寫入搜查、查證、提示、指認紀錄，再依遊戲公式算出
--   分數 = 500 ＋ 已取得關鍵證據 − 50 × 提示 − 100 × 錯誤指認（與後端 ScoringService 相同，範圍 0～max_score）
-- 需要先有 TF-001、TF-002 與 migrations/V11_02。本檔不含兇手姓名：指認對象由 case_solutions 決定。

SET NAMES utf8mb4;
START TRANSACTION;

DELETE FROM users WHERE is_demo = TRUE; -- 進度、證據、指認、紀錄以 ON DELETE CASCADE 一併刪除

CREATE TEMPORARY TABLE demo_players (seq INT PRIMARY KEY, nickname VARCHAR(50) NOT NULL);
INSERT INTO demo_players (seq, nickname) VALUES
(1, 'Joan'),
(2, 'Max'),
(3, 'David'),
(4, 'William'),
(5, '小葵'),
(6, '小美'),
(7, 'Kevin'),
(8, '阿明'),
(9, 'Emily'),
(10, '小宇'),
(11, 'Jason'),
(12, '小安'),
(13, 'Amy'),
(14, '阿傑'),
(15, 'Leo'),
(16, '小婷'),
(17, 'Eric'),
(18, '糖糖'),
(19, 'Ryan'),
(20, '小魚'),
(21, 'Sophia'),
(22, '阿哲'),
(23, 'Peter'),
(24, '小雨'),
(25, 'Tina'),
(26, '大頭'),
(27, 'Andy'),
(28, '小晴'),
(29, 'Lucas'),
(30, '阿凱'),
(31, 'Vivian'),
(32, '小胖'),
(33, 'Jerry'),
(34, '妞妞'),
(35, 'Alice'),
(36, '阿豪'),
(37, 'Oscar'),
(38, '小芸'),
(39, 'Cindy'),
(40, '阿寶'),
(41, 'Daniel'),
(42, '樂樂'),
(43, 'Grace'),
(44, '小杰'),
(45, 'Nina'),
(46, '阿翔');

-- locations：搜查過的地點（位元 1、2、4、8 依序為案件的第 1～4 個地點）
-- started_ago：幾分鐘前開案；minutes：花了幾分鐘破案
CREATE TEMPORARY TABLE demo_plan (
  seq INT NOT NULL, case_code VARCHAR(30) NOT NULL, locations INT NOT NULL, hints INT NOT NULL, wrongs INT NOT NULL,
  started_ago INT NOT NULL, minutes INT NOT NULL, PRIMARY KEY (seq, case_code));
INSERT INTO demo_plan VALUES
(1, 'TF-001', 11, 1, 0, 4792, 62),
(2, 'TF-001', 5, 0, 1, 2663, 27),
(3, 'TF-002', 6, 2, 1, 3335, 76),
(4, 'TF-001', 6, 3, 0, 4589, 40),
(4, 'TF-002', 15, 0, 1, 4252, 85),
(5, 'TF-001', 14, 0, 1, 3652, 61),
(5, 'TF-002', 6, 1, 2, 2646, 54),
(6, 'TF-001', 11, 1, 2, 3075, 51),
(6, 'TF-002', 15, 1, 0, 1898, 60),
(7, 'TF-001', 15, 3, 0, 3206, 67),
(7, 'TF-002', 7, 0, 2, 2079, 45),
(8, 'TF-001', 7, 2, 1, 3766, 53),
(9, 'TF-001', 3, 3, 1, 2731, 65),
(10, 'TF-001', 14, 3, 0, 3864, 31),
(10, 'TF-002', 15, 0, 1, 3649, 63),
(11, 'TF-002', 7, 0, 0, 3509, 76),
(12, 'TF-001', 15, 4, 0, 5341, 53),
(12, 'TF-002', 7, 1, 1, 4745, 74),
(13, 'TF-001', 5, 2, 0, 2670, 48),
(13, 'TF-002', 7, 1, 0, 1894, 34),
(14, 'TF-002', 3, 0, 1, 3565, 56),
(15, 'TF-001', 11, 1, 1, 5002, 31),
(16, 'TF-001', 15, 3, 1, 3595, 83),
(16, 'TF-002', 11, 0, 2, 2829, 65),
(17, 'TF-001', 14, 1, 0, 3652, 38),
(17, 'TF-002', 15, 0, 0, 2175, 46),
(18, 'TF-001', 3, 0, 1, 5368, 50),
(18, 'TF-002', 15, 4, 0, 3981, 83),
(19, 'TF-001', 6, 1, 0, 2838, 39),
(19, 'TF-002', 15, 1, 1, 2014, 54),
(20, 'TF-001', 15, 1, 1, 4985, 57),
(20, 'TF-002', 15, 1, 0, 4010, 73),
(21, 'TF-001', 5, 0, 0, 2957, 73),
(21, 'TF-002', 15, 1, 2, 1859, 64),
(22, 'TF-001', 6, 2, 2, 5146, 35),
(23, 'TF-001', 15, 2, 2, 2913, 35),
(23, 'TF-002', 15, 1, 2, 1528, 72),
(24, 'TF-001', 15, 3, 0, 5652, 35),
(25, 'TF-001', 15, 4, 0, 3878, 65),
(25, 'TF-002', 3, 3, 0, 3520, 62),
(26, 'TF-001', 3, 3, 1, 5384, 42),
(27, 'TF-002', 15, 3, 0, 5883, 66),
(28, 'TF-001', 11, 0, 1, 5076, 81),
(28, 'TF-002', 15, 2, 0, 3966, 82),
(29, 'TF-001', 14, 1, 0, 3776, 43),
(29, 'TF-002', 15, 1, 0, 2802, 71),
(30, 'TF-001', 6, 0, 0, 5584, 78),
(31, 'TF-001', 5, 2, 0, 3746, 60),
(31, 'TF-002', 15, 0, 1, 3285, 57),
(32, 'TF-001', 6, 0, 2, 4370, 36),
(33, 'TF-001', 3, 0, 0, 4707, 80),
(33, 'TF-002', 14, 0, 0, 4023, 42),
(34, 'TF-002', 3, 1, 0, 5347, 39),
(35, 'TF-001', 15, 1, 1, 2989, 32),
(36, 'TF-001', 15, 1, 2, 3868, 80),
(36, 'TF-002', 5, 4, 0, 2501, 52),
(37, 'TF-001', 5, 4, 0, 3539, 70),
(37, 'TF-002', 15, 3, 0, 3413, 62),
(38, 'TF-001', 14, 0, 1, 3691, 84),
(38, 'TF-002', 11, 0, 1, 2518, 76),
(39, 'TF-002', 14, 2, 1, 4553, 58),
(40, 'TF-001', 5, 2, 0, 3177, 39),
(40, 'TF-002', 6, 0, 0, 2376, 75),
(41, 'TF-001', 7, 2, 1, 5826, 71),
(42, 'TF-001', 13, 2, 0, 2952, 42),
(43, 'TF-001', 6, 0, 2, 4852, 35),
(44, 'TF-001', 14, 0, 1, 5216, 28),
(44, 'TF-002', 7, 1, 1, 3783, 50),
(45, 'TF-001', 5, 3, 0, 2694, 77),
(45, 'TF-002', 5, 3, 1, 1331, 81),
(46, 'TF-001', 15, 2, 2, 3776, 58);

INSERT INTO users (username, email, password_hash, display_name, is_demo, created_at)
SELECT CONCAT('demo_', LPAD(d.seq, 2, '0')), CONCAT('demo_', LPAD(d.seq, 2, '0'), '@example.invalid'),
       'DEMO-ACCOUNT-LOGIN-DISABLED', d.nickname, TRUE, NOW() - INTERVAL MAX(p.started_ago) + 5 MINUTE
FROM demo_players d JOIN demo_plan p ON p.seq = d.seq
GROUP BY d.seq, d.nickname;

INSERT INTO user_case_progress (user_id, case_id, status, started_at, completed_at)
SELECT u.user_id, c.case_id, 'SOLVED', NOW() - INTERVAL p.started_ago MINUTE,
       NOW() - INTERVAL p.started_ago - p.minutes MINUTE
FROM demo_plan p
JOIN users u ON u.username = CONCAT('demo_', LPAD(p.seq, 2, '0')) AND u.is_demo
JOIN cases c ON c.case_code = p.case_code;

-- 搜查地點：取得該地點的全部證據（與遊戲規則相同）
INSERT INTO user_evidence (progress_id, case_evidence_id, collected_at)
WITH loc AS (
  SELECT case_id, found_location, DENSE_RANK() OVER (PARTITION BY case_id ORDER BY MIN(display_order)) AS loc_no
  FROM case_evidence WHERE obtained_by = 'INVESTIGATE' GROUP BY case_id, found_location)
SELECT g.progress_id, ce.case_evidence_id, g.started_at + INTERVAL 3 * loc.loc_no MINUTE
FROM demo_plan p
JOIN users u ON u.username = CONCAT('demo_', LPAD(p.seq, 2, '0')) AND u.is_demo
JOIN cases c ON c.case_code = p.case_code
JOIN user_case_progress g ON g.user_id = u.user_id AND g.case_id = c.case_id
JOIN loc ON loc.case_id = c.case_id AND (p.locations & (1 << (loc.loc_no - 1))) > 0
JOIN case_evidence ce ON ce.case_id = c.case_id AND ce.found_location = loc.found_location AND ce.obtained_by = 'INVESTIGATE';

-- 警政資料庫查證：指認前一定要全部完成。solved_answer 留空，不寫入不是實際查詢得到的數字
INSERT INTO user_data_checks (progress_id, case_data_check_id, attempts, solved_at)
SELECT g.progress_id, k.case_data_check_id, 1 + ((g.progress_id + k.check_order) % 4 = 0), g.completed_at - INTERVAL 8 MINUTE
FROM user_case_progress g JOIN users u ON u.user_id = g.user_id AND u.is_demo
JOIN case_data_checks k ON k.case_id = g.case_id;

INSERT INTO user_evidence (progress_id, case_evidence_id, collected_at)
SELECT d.progress_id, k.unlock_case_evidence_id, d.solved_at
FROM user_data_checks d
JOIN case_data_checks k ON k.case_data_check_id = d.case_data_check_id
JOIN user_case_progress g ON g.progress_id = d.progress_id
JOIN users u ON u.user_id = g.user_id AND u.is_demo;

INSERT INTO investigation_logs (progress_id, action_type, case_evidence_id, detail, created_at)
SELECT e.progress_id, IF(ce.obtained_by = 'DATA_CHECK', 'DATA_CHECK', 'COLLECT_EVIDENCE'), e.case_evidence_id,
       '示範資料', e.collected_at
FROM user_evidence e
JOIN case_evidence ce ON ce.case_evidence_id = e.case_evidence_id
JOIN user_case_progress g ON g.progress_id = e.progress_id
JOIN users u ON u.user_id = g.user_id AND u.is_demo;

-- 提示：只能用已解鎖的線索，依順序取前幾則
INSERT INTO investigation_logs (progress_id, action_type, detail, created_at)
SELECT h.progress_id, 'REQUEST_HINT', CONCAT('case_clue_id=', h.case_clue_id), h.started_at + INTERVAL 14 MINUTE
FROM (
  SELECT g.progress_id, g.started_at, cc.case_clue_id, p.hints,
         ROW_NUMBER() OVER (PARTITION BY g.progress_id ORDER BY cc.unlock_order) AS hint_no
  FROM demo_plan p
  JOIN users u ON u.username = CONCAT('demo_', LPAD(p.seq, 2, '0')) AND u.is_demo
  JOIN cases c ON c.case_code = p.case_code
  JOIN user_case_progress g ON g.user_id = u.user_id AND g.case_id = c.case_id
  JOIN case_clues cc ON cc.case_id = c.case_id
  LEFT JOIN user_evidence e ON e.progress_id = g.progress_id AND e.case_evidence_id = cc.required_case_evidence_id
  WHERE cc.required_case_evidence_id IS NULL OR e.user_evidence_id IS NOT NULL
) h WHERE h.hint_no <= h.hints;

-- 指認：先錯幾次，最後一次正確
INSERT INTO accusations (progress_id, accused_case_suspect_id, reasoning, is_correct, created_at)
SELECT a.progress_id, a.case_suspect_id, '示範資料', FALSE, a.completed_at - INTERVAL 2 * (a.wrongs - a.wrong_no + 1) MINUTE
FROM (
  SELECT g.progress_id, g.completed_at, cs.case_suspect_id, p.wrongs,
         ROW_NUMBER() OVER (PARTITION BY g.progress_id ORDER BY (cs.case_suspect_id + p.seq) % 4) AS wrong_no
  FROM demo_plan p
  JOIN users u ON u.username = CONCAT('demo_', LPAD(p.seq, 2, '0')) AND u.is_demo
  JOIN cases c ON c.case_code = p.case_code
  JOIN user_case_progress g ON g.user_id = u.user_id AND g.case_id = c.case_id
  JOIN case_solutions s ON s.case_id = c.case_id
  JOIN case_suspects cs ON cs.case_id = c.case_id AND cs.case_suspect_id <> s.murderer_case_suspect_id
) a WHERE a.wrong_no <= a.wrongs;

INSERT INTO accusations (progress_id, accused_case_suspect_id, reasoning, is_correct, created_at)
SELECT g.progress_id, s.murderer_case_suspect_id, '示範資料', TRUE, g.completed_at
FROM user_case_progress g JOIN users u ON u.user_id = g.user_id AND u.is_demo
JOIN case_solutions s ON s.case_id = g.case_id;

-- 由上面的紀錄算出提示數、指認次數與分數
UPDATE user_case_progress g
JOIN users u ON u.user_id = g.user_id AND u.is_demo
JOIN cases c ON c.case_id = g.case_id
JOIN (SELECT progress_id, COUNT(*) AS attempts, SUM(NOT is_correct) AS wrongs FROM accusations GROUP BY progress_id) a
  ON a.progress_id = g.progress_id
LEFT JOIN (SELECT progress_id, COUNT(*) AS hints FROM investigation_logs WHERE action_type = 'REQUEST_HINT' GROUP BY progress_id) h
  ON h.progress_id = g.progress_id
LEFT JOIN (SELECT e.progress_id, SUM(ce.points) AS points FROM user_evidence e
           JOIN case_evidence ce ON ce.case_evidence_id = e.case_evidence_id AND ce.is_key_evidence GROUP BY e.progress_id) k
  ON k.progress_id = g.progress_id
SET g.attempts = a.attempts,
    g.hints_used = COALESCE(h.hints, 0),
    g.score = GREATEST(0, LEAST(CAST(c.max_score AS SIGNED),
              500 + CAST(COALESCE(k.points, 0) AS SIGNED) - 50 * COALESCE(h.hints, 0) - 100 * CAST(a.wrongs AS SIGNED)));

UPDATE accusations a
JOIN user_case_progress g ON g.progress_id = a.progress_id
JOIN users u ON u.user_id = g.user_id AND u.is_demo
SET a.score_awarded = g.score
WHERE a.is_correct;

DROP TEMPORARY TABLE demo_plan;
DROP TEMPORARY TABLE demo_players;
COMMIT;
