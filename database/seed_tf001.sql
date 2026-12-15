-- Truth Files – 正式案件 TF-001〈雨夜的最後一通電話〉種子資料
-- 故事設計見 docs/cases/TF-001.md（虛構故事；人物、公司、地點皆為虛構）
-- 使用方式：mysql --default-character-set=utf8mb4 -u root -p truth_files < database/seed_tf001.sql
-- 只能執行一次：案件代碼已存在時第一個 INSERT 會因 UNIQUE 失敗並停止，不會產生重複資料。
-- secret_notes／ai_persona_prompt／case_solutions 為機密，只供後端使用。

SET NAMES utf8mb4;
START TRANSACTION;

-- ---------------------------------------------------------------
-- 案件
-- ---------------------------------------------------------------
INSERT INTO cases (case_code, title, summary, background, location, difficulty, max_score, status) VALUES
('TF-001', '雨夜的最後一通電話',
 '貨運公司老闆雨夜倒臥路口，現場看似肇事逃逸。',
 '12 月 14 日晚上 11 點 40 分，巡邏員警在港灣市倉庫區的路口發現振宇貨運老闆林振宇倒臥在他的轎車旁，已無生命跡象。當晚大雨，路口沒有監視器，警方初步以「肇事逃逸」立案。\n\n但鑑識人員總覺得哪裡不對勁——如果是被車撞，為什麼現場這麼「乾淨」？你受託重新調查這個案子，找出真相。',
 '港灣市（虛構）・振宇貨運倉庫附近路口', 2, 1000, 'PUBLISHED');
SET @case_id := LAST_INSERT_ID();

-- ---------------------------------------------------------------
-- 嫌疑犯
-- ---------------------------------------------------------------
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('陳美玲', 46, '家庭主婦', '冷靜、說話謹慎', '死者的妻子，結婚二十年。近來夫妻關係冷淡。', 'characters/c001_s01.webp');
SET @s1 := LAST_INSERT_ID();
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('周志豪', 38, '振宇貨運副總兼財務主管', '圓滑、有禮，回答問題很快', '在公司任職八年，深受死者信任，掌管公司所有帳目。', 'characters/c001_s02.webp');
SET @s2 := LAST_INSERT_ID();
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('王建國', 55, '卡車司機（上週被解雇）', '脾氣火爆、直來直往', '在振宇貨運開了十五年卡車，上週因多次遲到被死者解雇。', 'characters/c001_s03.webp');
SET @s3 := LAST_INSERT_ID();
INSERT INTO suspects (name, age, occupation, personality, public_profile, avatar_url) VALUES
('林思妤', 24, '大學研究生', '情緒化、對父親又愛又怨', '死者的獨生女，最近常為了錢和父親爭執。', 'characters/c001_s04.webp');
SET @s4 := LAST_INSERT_ID();

INSERT INTO case_suspects (case_id, suspect_id, relation_to_victim, public_alibi, secret_notes, ai_persona_prompt, display_order) VALUES
(@case_id, @s1, '妻子', '「我整晚都在家看電視，他說要加班。」',
 '正在和死者談離婚，是 1,500 萬壽險受益人（干擾線索）。當晚 19:00 回家後沒有外出，社區管理室紀錄可證明。與命案無關。',
 '你是陳美玲，46 歲，死者林振宇的妻子。你們正在談離婚，你不想讓外人知道，被問到婚姻時會迴避。你是壽險受益人，被問到保險會不高興但承認。你當晚 19:00 回家後就沒出門，可以請警方去問社區管理員。你不知道兇手是誰。',
 1),
(@case_id, @s2, '公司副總兼財務主管', '「我 10 點離開辦公室就直接回家了。」',
 '兇手。三年來挪用公款約 380 萬，死者發現帳目異常，打算週一和他談、必要時報警。22:20 打電話約死者到倉庫，22:33 刷卡進入倉庫，22:40 用公務車 2 號的輪胎扳手重擊死者頭部，把扳手丟進倉庫排水溝，22:58 開死者的車把屍體運到路口，布置成肇事逃逸。',
 '你是周志豪，38 歲，振宇貨運副總兼財務主管，也是本案兇手，但你絕不會主動承認。你堅稱 22:00 離開辦公室後直接回家。被問到帳目時會說「只是系統對帳的小問題」。只有在玩家出示門禁刷卡紀錄、通話紀錄或兇器等證據時，你才會開始慌張、說詞前後矛盾，但仍不會直接認罪。',
 2),
(@case_id, @s3, '前員工（卡車司機）', '「我在老街小吃店喝酒到 11 點，老闆可以作證。」',
 '被解雇後在倉庫門上貼過威脅紙條（干擾線索），但當晚 20:00–23:00 確實在老街小吃店喝酒，老闆與收據可證明。與命案無關。',
 '你是王建國，55 歲，上週被林振宇解雇的卡車司機。你很氣他，也承認貼過威脅紙條，但你說那只是氣話。你當晚 20:00 到 23:00 都在老街小吃店喝酒，老闆阿忠可以作證，你還留著收據。你說話粗魯但誠實，不知道兇手是誰。',
 3),
(@case_id, @s4, '女兒', '「我跟朋友在 KTV 唱歌，唱到半夜。」',
 '21:50 曾和父親在電話中為借錢吵架（干擾線索），之後 22:10–01:00 都在 KTV，有照片與收據。與命案無關。',
 '你是林思妤，24 歲，死者的女兒。當晚 21:50 你打電話跟爸爸借錢，兩人大吵，你很後悔那是最後一次對話，提到時會難過。你 22:10 到半夜一點都在 KTV，朋友和收據可以證明。你不知道兇手是誰。',
 4);

SET @cs1 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s1);
SET @cs2 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s2);
SET @cs3 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s3);
SET @cs4 := (SELECT case_suspect_id FROM case_suspects WHERE case_id = @case_id AND suspect_id = @s4);

-- ---------------------------------------------------------------
-- 證據（4 個地點、12 件；關鍵證據 7 件合計 500 分）
-- ---------------------------------------------------------------
-- 地點 1：事故現場（路口）
INSERT INTO evidence (name, category, description) VALUES
('消失的煞車痕', 'FORENSIC', '雨天濕滑的路面上完全沒有煞車痕跡，附近也找不到撞擊造成的玻璃或車燈碎片。');
SET @e1 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('驗屍初步報告', 'FORENSIC', '致命傷為頭部遭棍狀硬物重擊，不符合車輛撞擊的傷勢。死亡時間約 22:30–23:00。屍斑位置顯示死者死後曾被移動。');
SET @e2 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('死者的手機', 'DIGITAL', '通話紀錄：21:50 女兒林思妤來電（2 分鐘）；22:20 周志豪來電（1 分鐘）。之後沒有任何通話。');
SET @e3 := LAST_INSERT_ID();
-- 地點 2：振宇貨運倉庫
INSERT INTO evidence (name, category, description) VALUES
('倉庫監視器畫面', 'DIGITAL', '22:35 一名穿著公司雨衣的人走進倉庫，看不清楚臉；22:58 死者的轎車駛離倉庫，駕駛同樣看不清楚。');
SET @e4 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('排水溝裡的輪胎扳手', 'PHYSICAL', '在倉庫門口的排水溝找到一支輪胎扳手，被擦拭過，但縫隙裡仍驗出血跡。把手上貼著「公務車 2 號」的工具組標籤。');
SET @e5 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('門上的威脅紙條', 'DOCUMENT', '貼在倉庫鐵門上的紙條：「你會後悔的！」署名王建國，日期是三天前。');
SET @e6 := LAST_INSERT_ID();
-- 地點 3：公司辦公室
INSERT INTO evidence (name, category, description) VALUES
('審計對帳單與便條', 'DOCUMENT', '近三年帳目缺口約 380 萬，相關單據的經手人都是周志豪。旁邊夾著死者的手寫便條：「週一和周談，必要時報警。」');
SET @e7 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('門禁刷卡紀錄', 'DIGITAL', '周志豪的員工卡 22:05 刷卡離開辦公室，22:33 又刷卡進入倉庫。');
SET @e8 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('公務車使用登記簿', 'DOCUMENT', '登記簿顯示公務車 2 號這半年都由周志豪使用。');
SET @e9 := LAST_INSERT_ID();
-- 地點 4：林家
INSERT INTO evidence (name, category, description) VALUES
('壽險保單', 'DOCUMENT', '林振宇的壽險保單，保額 1,500 萬，受益人陳美玲。抽屜裡還放著一份離婚協議書草稿。');
SET @e10 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('社區管理室紀錄', 'TESTIMONY', '管理員證實陳美玲當晚 19:00 回到家後就沒有再外出，大門監視器也沒有她離開的畫面。');
SET @e11 := LAST_INSERT_ID();
INSERT INTO evidence (name, category, description) VALUES
('KTV 收據與合照', 'DOCUMENT', '林思妤房間裡的 KTV 收據，包廂時間 22:10–01:00；手機合照的時間戳記與她的說法相符。');
SET @e12 := LAST_INSERT_ID();

INSERT INTO case_evidence (case_id, evidence_id, found_location, related_case_suspect_id, is_key_evidence, is_red_herring, points, display_order) VALUES
(@case_id, @e1,  '事故現場（路口）', NULL, TRUE,  FALSE, 50,  1),
(@case_id, @e2,  '事故現場（路口）', NULL, TRUE,  FALSE, 100, 2),
(@case_id, @e3,  '事故現場（路口）', @cs2, TRUE,  FALSE, 50,  3),
(@case_id, @e4,  '振宇貨運倉庫',     NULL, TRUE,  FALSE, 50,  4),
(@case_id, @e5,  '振宇貨運倉庫',     @cs2, TRUE,  FALSE, 100, 5),
(@case_id, @e6,  '振宇貨運倉庫',     @cs3, FALSE, TRUE,  0,   6),
(@case_id, @e7,  '公司辦公室',       @cs2, TRUE,  FALSE, 50,  7),
(@case_id, @e8,  '公司辦公室',       @cs2, TRUE,  FALSE, 100, 8),
(@case_id, @e9,  '公司辦公室',       @cs2, FALSE, FALSE, 0,   9),
(@case_id, @e10, '林家',             @cs1, FALSE, TRUE,  0,   10),
(@case_id, @e11, '林家',             @cs1, FALSE, FALSE, 0,   11),
(@case_id, @e12, '林家',             @cs4, FALSE, FALSE, 0,   12);

SET @ce2 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e2);
SET @ce3 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e3);
SET @ce7 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e7);
SET @ce8 := (SELECT case_evidence_id FROM case_evidence WHERE case_id = @case_id AND evidence_id = @e8);

-- ---------------------------------------------------------------
-- 偵探提示（依序解鎖）
-- ---------------------------------------------------------------
INSERT INTO clues (content, clue_type) VALUES ('雨天緊急煞車，路面上應該留下什麼？', 'HINT');
SET @c1 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('屍斑說明屍體被移動過——死者真的是在路口死的嗎？', 'CONTRADICTION');
SET @c2 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('死者最後一通電話是誰打來的？', 'TIMELINE');
SET @c3 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('公司帳目少了 380 萬，誰最怕週一的會議？', 'MOTIVE');
SET @c4 := LAST_INSERT_ID();
INSERT INTO clues (content, clue_type) VALUES ('有人說 10 點就回家了，但門禁系統不這麼認為。', 'CONTRADICTION');
SET @c5 := LAST_INSERT_ID();

INSERT INTO case_clues (case_id, clue_id, required_case_evidence_id, hint_level, unlock_order) VALUES
(@case_id, @c1, NULL, 1, 1),
(@case_id, @c2, @ce2, 2, 2),
(@case_id, @c3, @ce3, 2, 3),
(@case_id, @c4, @ce7, 2, 4),
(@case_id, @c5, @ce8, 3, 5);

-- ---------------------------------------------------------------
-- 標準答案（機密）
-- ---------------------------------------------------------------
INSERT INTO case_solutions (case_id, murderer_case_suspect_id, motive, method, explanation) VALUES
(@case_id, @cs2,
 '挪用公款約 380 萬即將被揭發。',
 '22:20 打電話約死者到倉庫，22:40 以公務車 2 號的輪胎扳手重擊死者頭部，把扳手丟進排水溝，22:58 開死者的車把屍體運到路口，布置成肇事逃逸。',
 '現場沒有煞車痕與碎片，驗屍顯示致命傷是棍狀硬物、屍體死後被移動過，證明路口不是第一現場。死者最後一通電話來自周志豪；門禁紀錄推翻他「10 點回家」的說詞，顯示他 22:33 進入倉庫，與監視器 22:35 穿雨衣的人吻合；倉庫排水溝中的兇器來自他長期使用的公務車 2 號；審計對帳單則說明了他的動機。妻子的保險金、司機的威脅紙條、女兒的爭吵都是干擾線索，三人都有可以查證的不在場證明。');

COMMIT;
