-- Truth Files – 封存檔案 TF-003～TF-008（status = LOCKED，只在案件列表顯示，不能開案）
-- 全部是虛構故事，不模擬真實命案。只有公開資訊：沒有嫌疑犯、證據、提示或標準答案。
-- 需要先執行 schema.sql（或 migrations/V11_01）。
-- 使用方式：mysql --default-character-set=utf8mb4 -u root -p truth_files < database/seed_locked_cases.sql
-- 只能執行一次：案件代碼已存在時 INSERT 會因 UNIQUE 失敗，不會產生重複資料。

SET NAMES utf8mb4;
START TRANSACTION;

INSERT INTO cases (case_code, title, summary, background, location, difficulty, max_score, status) VALUES
('TF-003', '午夜加油站的不在場證明', '一張加油發票證明他不在現場，但發票上的時間太完美了。', '此檔案尚未解密。', NULL, 2, 1000, 'LOCKED'),
('TF-004', '失控的外送員', '最後一單顯示已送達，外送員卻再也沒有回來。', '此檔案尚未解密。', NULL, 2, 1000, 'LOCKED'),
('TF-005', '沒有煞車痕的雨夜', '車子衝出彎道，路面上卻找不到任何煞車的痕跡。', '此檔案尚未解密。', NULL, 3, 1000, 'LOCKED'),
('TF-006', '目擊者的第二份口供', '同一位目擊者，兩份口供，只有一個細節不同。', '此檔案尚未解密。', NULL, 3, 1000, 'LOCKED'),
('TF-007', '校門口的假監視器', '校門口的監視器從未通電，卻有人交出了錄影畫面。', '此檔案尚未解密。', NULL, 4, 1000, 'LOCKED'),
('TF-008', '第三位保險受益人', '保單上出現第三個名字，家屬卻沒有人認識。', '此檔案尚未解密。', NULL, 5, 1000, 'LOCKED');

COMMIT;
