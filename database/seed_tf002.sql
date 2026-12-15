-- Truth Files – 正式案件 TF-002〈被竄改的安全報告〉種子資料
-- 故事設計見 docs/cases/TF-002.md（虛構故事；人物、公司、研究中心、港灣市皆為虛構）
-- 需要先執行 schema.sql（或 migrations/V9_01）：本案使用 case_data_checks（警政資料庫查證）。
-- 使用方式：mysql --default-character-set=utf8mb4 -u root -p truth_files < database/seed_tf002.sql
-- 只能執行一次：案件代碼已存在時第一個 INSERT 會因 UNIQUE 失敗並停止，不會產生重複資料。
-- secret_notes／ai_persona_prompt／case_solutions／case_data_checks.query_spec 為機密，只供後端使用。
-- 查證答案「不」寫在這裡：玩家送出時，後端依 query_spec 即時從 open_traffic_accidents 計算。

SET NAMES utf8mb4;
START TRANSACTION;

INSERT INTO cases (case_code, title, summary, background, location, difficulty, max_score, status) VALUES
('TF-002', '被竄改的安全報告',
 '交通安全研究員倒在資料室，桌上兩份投標報告，其中一份的數字是假的。',
 '12 月 20 日早上 7 點半，清潔人員在港灣市交通安全研究中心的資料室，發現資深研究員許文心倒在地上，已經沒有生命跡象。\n\n許文心是市政府「雨夜交通安全改善計畫」標案的評審委員，這個 4,800 萬的標案只剩兩家公司競爭。她桌上攤著兩家的投標報告，便條紙上寫著：「其中一份報告引用的警政數字是假的。明早送審議會。」\n\n兩位投標公司的負責人當晚都來找過她。你受託調查——報告裡的數字是真是假，查一查警政資料庫就知道。',
 '港灣市（虛構）・港灣市交通安全研究中心', 3, 1000, 'PUBLISHED');
SET @case_id := LAST_INSERT_ID();

-- ---------------------------------------------------------------
-- 嫌疑犯
-- ---------------------------------------------------------------
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('鄭立誠', 50, '立誠交通顧問 負責人', '沉穩、說話慢條斯理，對數字很有自信', '經營交通顧問公司二十年，這次標案的投標者之一。', 'characters/c002_s01.webp');
SET @s1 := LAST_INSERT_ID();
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('葉宗翰', 41, '宗翰數據科技 執行長', '口才好、自信，被質疑時會變得急躁', '新創公司執行長，主打「雨夜酒駕偵測系統」，這次標案的投標者之一。', 'characters/c002_s02.webp');
SET @s2 := LAST_INSERT_ID();
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('蔡雅婷', 29, '研究中心研究助理', '緊張、容易自責，說話很快', '許文心的研究助理，負責整理標案資料。', 'characters/c002_s03.webp');
SET @s3 := LAST_INSERT_ID();
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('陳家豪', 48, '餐廳老闆', '疲憊、防衛心強', '許文心的前夫，離婚五年，最近餐廳經營困難。', 'characters/c002_s04.webp');
SET @s4 := LAST_INSERT_ID();

INSERT INTO case_suspects (case_id, suspect_id, relation_to_victim, public_alibi, secret_notes, ai_persona_prompt, display_order) VALUES
(@case_id, @s1, '投標者（立誠交通顧問）', '「我 8 點半去找她討論評審意見，9 點 10 分就走了，她那時好好的。」',
 '報告裡引用的統計全部正確。當晚 20:28–21:10 和許文心討論評審意見，離開時她還活著。看起來可疑是因為標案金額大、又是當晚第一位訪客（干擾）。與命案無關。',
 '你是鄭立誠，50 歲，立誠交通顧問負責人，標案投標者。你承認這個標案對公司很重要，壓力很大。你 20:28 到研究中心，和許文心討論評審意見，21:10 離開時她還好好的，你離開時在大門口和葉宗翰擦身而過。你對自己報告裡的數字很有信心，被質疑時會說「歡迎去查警政署的公開資料」。你不知道兇手是誰，也不會說出任何你報告以外的統計數字。',
 1),
(@case_id, @s2, '投標者（宗翰數據科技）', '「我 9 點 15 分到，談了半小時就離開。我們的數據全部來自警政署。」',
 '兇手。為了讓「雨夜酒駕偵測系統」顯得必要，在投標報告中捏造三個「警政署統計」：夜間 22–23 時全年超過 6 萬件且為全天最多、雨天事故占三成以上、A1 頭號肇因是酒駕。公司已用這份報告申請到 600 萬預審補助。21:14 到研究中心，許文心當面質問數字不符並說明早送審議會，爭執中他用桌上的獎座擊中她頭部，擦拭獎座後 21:50 離開。',
 '你是葉宗翰，41 歲，宗翰數據科技執行長，也是本案兇手，但你絕不會主動承認。你堅稱 21:14 到、聊了半小時、離開時許文心還活著。你一再強調報告的數據「全部來自警政署」：夜間 22 到 23 時是事故最多的時段、全年超過 6 萬件；雨天事故占三成以上；A1 死亡事故的頭號肇因是酒駕。被出示查證結果時，你會辯稱「計算方式不同」「版本不一樣」，越來越急躁、說詞前後矛盾，但仍不會直接認罪。除了上述報告內容，你不會說出其他統計數字。',
 2),
(@case_id, @s3, '研究助理', '「那天晚上 9 點到 11 點我在家開線上會議。」',
 '上週因資料整理錯誤被許文心嚴厲責備，曾在同事群組抱怨「受夠她了」（干擾線索）。當晚 21:00–23:00 線上會議全程出席並有錄影。與命案無關。',
 '你是蔡雅婷，29 歲，許文心的研究助理。上週你整理的資料出錯被她罵得很兇，你在群組抱怨過，現在非常後悔，提到時會自責。當晚 21:00 到 23:00 你在家開線上會議，有錄影和出席紀錄。你知道許文心最近在核對兩份投標報告的數字，但不知道是哪一份有問題，也不知道兇手是誰。',
 3),
(@case_id, @s4, '前夫', '「我整晚都在醫院陪生病的兒子。」',
 '欠許文心 80 萬，曾傳簡訊「再逼我你會後悔」（干擾線索）。當晚 20:40–01:10 在醫院急診陪兒子，有掛號與監視器紀錄。與命案無關。',
 '你是陳家豪，48 歲，許文心的前夫，經營餐廳但最近周轉困難，欠她 80 萬。你承認傳過那封語氣很衝的簡訊，說那只是氣話。當晚 20:40 你帶發燒的兒子去醫院急診，凌晨 1 點多才離開，醫院有紀錄。你對她的工作不了解，也不知道兇手是誰。',
 4);

SET @cs1 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s1);
SET @cs2 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s2);
SET @cs3 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s3);
SET @cs4 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s4);

-- ---------------------------------------------------------------
-- 證據：4 個地點 11 件（搜查取得）＋ 3 件查證結果（警政資料庫查證後解鎖）
-- 關鍵證據 7 件合計 500 分
-- ---------------------------------------------------------------
-- 地點 1：資料室（現場）
INSERT INTO evidence (name, category, description) VALUES
('驗屍初步報告', 'FORENSIC', '頭部遭鈍器重擊致死，死亡時間約 20:45–22:00。');
SET @e1 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('擦拭過的獎座', 'PHYSICAL', '「年度交通安全研究獎」獎座，底座有血跡，表面被擦拭過，驗不出指紋。');
SET @e2 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('許文心的便條', 'DOCUMENT', '「其中一份報告引用的警政數字是假的。明早送審議會。」沒有寫是哪一份。');
SET @e3 := LAST_INSERT_ID();
-- 地點 2：研究中心大門
INSERT INTO evidence (name, category, description) VALUES
('門禁訪客紀錄', 'DIGITAL', '鄭立誠 20:28 進、21:10 出；葉宗翰 21:14 進、21:50 出。兩人都在死亡時間內來過。');
SET @e4 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('停車場監視器', 'DIGITAL', '鄭立誠的車 21:13 離開；葉宗翰的車 21:53 離開。畫面中看不清兩人的神情。');
SET @e5 := LAST_INSERT_ID();
-- 地點 3：評審辦公室
INSERT INTO evidence (name, category, description) VALUES
('立誠顧問投標報告', 'DOCUMENT', '「依警政署統計，22–23 時的事故約 1.5 萬件，遠低於傍晚尖峰；雨天事故約占一成；A1 死亡事故的主要肇因以分心駕駛居首。」');
SET @e6 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('宗翰數據投標報告', 'DOCUMENT', '「依警政署統計，夜間 22–23 時是全天事故最多的時段，全年超過 6 萬件；雨天事故占全年三成以上；A1 死亡事故的頭號肇因是酒駕。」');
SET @e7 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('助理的抱怨訊息', 'DIGITAL', '蔡雅婷在同事群組：「受夠她了，每個數字都要重算三次。」');
SET @e8 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('線上會議出席紀錄', 'DOCUMENT', '蔡雅婷 21:00–23:00 全程出席線上會議，有錄影。');
SET @e9 := LAST_INSERT_ID();
-- 地點 4：許文心住處
INSERT INTO evidence (name, category, description) VALUES
('前夫的簡訊', 'DIGITAL', '陳家豪：「那 80 萬再逼我，你會後悔。」');
SET @e10 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('醫院急診紀錄', 'DOCUMENT', '陳家豪 20:40 陪兒子掛急診，01:10 才離開。');
SET @e11 := LAST_INSERT_ID();
-- 警政資料庫查證結果（說明不含數字，避免與即時資料不一致）
INSERT INTO evidence (name, category, description) VALUES
('查證結果：夜間事故件數', 'DOCUMENT', '你查到的真實件數與宗翰數據報告的「超過 6 萬件」相差甚遠，與立誠顧問的說法相符。22–23 時並不是事故最多的時段。');
SET @e12 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('查證結果：雨天事故比例', 'DOCUMENT', '真實比例與宗翰數據報告的「三成以上」明顯不符，立誠顧問的「約一成」才正確。');
SET @e13 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('查證結果：A1 頭號肇因', 'DOCUMENT', '警政資料顯示 A1 死亡事故的頭號肇因不是酒駕。宗翰數據報告的第三個數字也是錯的——許文心說的假報告就是這一份。');
SET @e14 := LAST_INSERT_ID();

INSERT INTO case_evidence (case_id, evidence_id, found_location, related_case_suspect_id, is_key_evidence, is_red_herring, points, display_order, obtained_by) VALUES
(@case_id, @e1,  '資料室（現場）', NULL, TRUE,  FALSE, 50,  1,  'INVESTIGATE'),
(@case_id, @e2,  '資料室（現場）', NULL, FALSE, FALSE, 0,   2,  'INVESTIGATE'),
(@case_id, @e3,  '資料室（現場）', NULL, TRUE,  FALSE, 50,  3,  'INVESTIGATE'),
(@case_id, @e4,  '研究中心大門',   @cs2, TRUE,  FALSE, 50,  4,  'INVESTIGATE'),
(@case_id, @e5,  '研究中心大門',   NULL, FALSE, FALSE, 0,   5,  'INVESTIGATE'),
(@case_id, @e6,  '評審辦公室',     @cs1, FALSE, FALSE, 0,   6,  'INVESTIGATE'),
(@case_id, @e7,  '評審辦公室',     @cs2, TRUE,  FALSE, 50,  7,  'INVESTIGATE'),
(@case_id, @e8,  '評審辦公室',     @cs3, FALSE, TRUE,  0,   8,  'INVESTIGATE'),
(@case_id, @e9,  '評審辦公室',     @cs3, FALSE, FALSE, 0,   9,  'INVESTIGATE'),
(@case_id, @e10, '許文心住處',     @cs4, FALSE, TRUE,  0,   10, 'INVESTIGATE'),
(@case_id, @e11, '許文心住處',     @cs4, FALSE, FALSE, 0,   11, 'INVESTIGATE'),
(@case_id, @e12, '警政資料庫',     @cs2, TRUE,  FALSE, 100, 12, 'DATA_CHECK'),
(@case_id, @e13, '警政資料庫',     @cs2, TRUE,  FALSE, 100, 13, 'DATA_CHECK'),
(@case_id, @e14, '警政資料庫',     @cs2, TRUE,  FALSE, 100, 14, 'DATA_CHECK');

SET @ce3  := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e3);
SET @ce7  := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e7);
SET @ce12 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e12);
SET @ce13 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e13);
SET @ce14 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e14);

-- ---------------------------------------------------------------
-- 警政資料庫查證任務（3 題，3 個不同維度；全部完成才能指認）
-- query_spec 只描述「怎麼算」，答案在玩家送出時即時計算。
-- ---------------------------------------------------------------
INSERT INTO case_data_checks (case_id, check_order, title, question, answer_type, query_spec, tolerance, unlock_case_evidence_id) VALUES
(@case_id, 1, '夜間事故件數（時段）',
 '宗翰數據的報告說「22–23 時全年超過 6 萬件」。請查出 2025 年全國 22:00–23:59 發生的事故件數（填整數）。',
 'INTEGER', '{"measure": "COUNT", "filter": {"year": 2025, "hourFrom": 22, "hourTo": 23}}', 0, @ce12),
(@case_id, 2, '雨天事故比例（天候）',
 '兩份報告對雨天事故的比例說法不同。請查出 2025 年全國天候為「雨」的事故，占當年全部事故的百分比（取到小數點後一位）。',
 'PERCENT', '{"measure": "SHARE", "filter": {"year": 2025, "weather": "雨"}, "base": {"year": 2025}}', 0.10, @ce13),
(@case_id, 3, 'A1 頭號肇因（肇因）',
 '誰說對了 A1 死亡事故的頭號肇因？請查出 2025 年全國 A1 事故中，件數最多的主要肇因。',
 'CATEGORY', '{"measure": "TOP", "filter": {"year": 2025, "accidentClass": "A1"}, "groupBy": "PRIMARY_CAUSE"}', 0, @ce14);

-- ---------------------------------------------------------------
-- 偵探提示（依序解鎖）
-- ---------------------------------------------------------------
INSERT INTO clues (content, clue_type) VALUES ('兩位投標者都在死亡時間內來過，現場物證分不出是誰。', 'HINT');
SET @c1 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('便條說有一份報告的數字是假的——兩份報告的數字你核對過嗎？', 'CONTRADICTION');
SET @c2 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('打開「警政資料庫」，把時段設在 22 到 23 時，看看全年有幾件。', 'HINT');
SET @c3 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('數字造假的那一方，最怕許文心明天去審議會。', 'MOTIVE');
SET @c4 := LAST_INSERT_ID();

INSERT INTO case_clues (case_id, clue_id, required_case_evidence_id, hint_level, unlock_order) VALUES
(@case_id, @c1, NULL,  1, 1),
(@case_id, @c2, @ce3,  2, 2),
(@case_id, @c3, @ce7,  2, 3),
(@case_id, @c4, @ce12, 3, 4);

-- ---------------------------------------------------------------
-- 標準答案（機密）
-- ---------------------------------------------------------------
INSERT INTO case_solutions (case_id, murderer_case_suspect_id, motive, method, explanation) VALUES
(@case_id, @cs2,
 '投標報告中捏造的警政統計即將被揭發，會失去標案，並被追究偽造文書與詐領補助。',
 '21:14 到研究中心，被許文心當面質問報告數字不符後，用桌上的獎座擊中她頭部，擦拭獎座後於 21:50 離開。',
 '鄭立誠與葉宗翰都在死亡時間（20:45–22:00）內來過，現場的獎座也被擦拭過，光靠物證分不出是誰。用警政資料庫查證後就很清楚：宗翰數據報告的三個「警政署統計」都和真實資料不符——22–23 時並不是事故最多的時段，件數遠低於 6 萬；雨天事故只占約一成；A1 死亡事故的頭號肇因也不是酒駕。立誠顧問的報告則與資料相符。許文心便條上說的假報告就是葉宗翰的，他是唯一怕她隔天去審議會的人。助理的抱怨與前夫的簡訊都是干擾線索，兩人都有可以查證的不在場證明。');

COMMIT;
