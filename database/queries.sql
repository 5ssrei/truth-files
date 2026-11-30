-- Truth Files – AI Detective：常用查詢範例（MySQL 8）
-- 參數以 @變數 表示，實際由後端以 PreparedStatement / JPA 傳入。

-- 1. 【JOIN】案件的嫌疑犯清單（不含機密欄位）
SELECT cs.case_suspect_id, s.name, s.age, s.occupation,
       cs.relation_to_victim, cs.public_alibi
FROM case_suspects cs
JOIN suspects s ON s.suspect_id = cs.suspect_id
WHERE cs.case_id = @case_id
ORDER BY cs.display_order;

-- 2. 【JOIN】某地點可調查的證據
SELECT ce.case_evidence_id, e.name, e.category, e.description
FROM case_evidence ce
JOIN evidence e ON e.evidence_id = ce.evidence_id
WHERE ce.case_id = @case_id AND ce.found_location = @location
ORDER BY ce.display_order;

-- 3. 【JOIN】玩家證據背包
SELECT e.name, e.category, e.description, ue.collected_at
FROM user_evidence ue
JOIN case_evidence ce ON ce.case_evidence_id = ue.case_evidence_id
JOIN evidence e       ON e.evidence_id = ce.evidence_id
WHERE ue.progress_id = @progress_id
ORDER BY ue.collected_at;

-- 4. 【JOIN】已解鎖的偵探線索（玩家已取得所需證據才顯示）
SELECT c.content, cc.hint_level
FROM case_clues cc
JOIN clues c ON c.clue_id = cc.clue_id
LEFT JOIN user_evidence ue
       ON ue.case_evidence_id = cc.required_case_evidence_id
      AND ue.progress_id = @progress_id
WHERE cc.case_id = @case_id
  AND (cc.required_case_evidence_id IS NULL OR ue.user_evidence_id IS NOT NULL)
ORDER BY cc.unlock_order;

-- 5. 【COUNT / GROUP BY】每個案件的通關人數與完成率
SELECT c.case_id, c.title,
       COUNT(p.progress_id) AS players,
       SUM(p.status = 'SOLVED') AS solved,
       ROUND(100 * SUM(p.status = 'SOLVED') / NULLIF(COUNT(p.progress_id), 0), 1) AS solve_rate_pct
FROM cases c
LEFT JOIN user_case_progress p ON p.case_id = c.case_id
GROUP BY c.case_id, c.title
ORDER BY solve_rate_pct DESC;

-- 6. 【AVG】各案件平均分數、平均提示使用次數（僅破案）
SELECT c.title,
       ROUND(AVG(p.score), 1)      AS avg_score,
       ROUND(AVG(p.hints_used), 2) AS avg_hints,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, p.started_at, p.completed_at)), 1) AS avg_minutes
FROM user_case_progress p
JOIN cases c ON c.case_id = p.case_id
WHERE p.status = 'SOLVED'
GROUP BY c.case_id, c.title
ORDER BY avg_score DESC;

-- 7. 【排行榜】總分排行（同分以較少提示、較早完成者優先）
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
LIMIT 50;

-- 8. 【排行榜】單一案件排行
SELECT u.display_name, p.score, p.hints_used, p.completed_at
FROM user_case_progress p
JOIN users u ON u.user_id = p.user_id
WHERE p.case_id = @case_id AND p.status = 'SOLVED'
ORDER BY p.score DESC, p.hints_used ASC, p.completed_at ASC
LIMIT 20;

-- 9. 【個人紀錄】某玩家的遊戲紀錄
SELECT c.title, p.status, p.score, p.attempts, p.hints_used, p.started_at, p.completed_at
FROM user_case_progress p
JOIN cases c ON c.case_id = p.case_id
WHERE p.user_id = @user_id
ORDER BY p.started_at DESC;

-- 10. 【GROUP BY】嫌疑犯被指認次數與正確率（平衡性分析）
SELECT c.title, s.name, COUNT(*) AS times_accused,
       SUM(a.is_correct) AS correct_times
FROM accusations a
JOIN case_suspects cs ON cs.case_suspect_id = a.accused_case_suspect_id
JOIN suspects s       ON s.suspect_id = cs.suspect_id
JOIN cases c          ON c.case_id = cs.case_id
GROUP BY c.case_id, c.title, s.suspect_id, s.name
ORDER BY times_accused DESC;

-- 11. 【統計】玩家行為：各類調查動作次數
SELECT action_type, COUNT(*) AS cnt
FROM investigation_logs
GROUP BY action_type
ORDER BY cnt DESC;

-- 12. 【統計】AI 對話量（每位嫌疑犯被詢問的訊息數與 token 用量）
SELECT s.name, COUNT(m.message_id) AS messages, SUM(m.tokens_used) AS tokens
FROM dialogue_messages m
JOIN dialogue_sessions ds ON ds.session_id = m.session_id
JOIN case_suspects cs     ON cs.case_suspect_id = ds.case_suspect_id
JOIN suspects s           ON s.suspect_id = cs.suspect_id
GROUP BY s.suspect_id, s.name
ORDER BY messages DESC;

-- ===============================================================
-- 公開資料統計（背景分析，不是命案資料）
-- ===============================================================

-- 13. 匯入筆數驗證（需 >= 200000）
SELECT COUNT(*) AS total_rows, MIN(occurred_at) AS earliest, MAX(occurred_at) AS latest
FROM open_traffic_accidents;

-- 14. 各年度 A1 / A2 件數、死亡、受傷
SELECT occurred_year, accident_class, COUNT(*) AS accidents,
       SUM(death_count) AS deaths, SUM(injury_count) AS injuries
FROM open_traffic_accidents
GROUP BY occurred_year, accident_class
ORDER BY occurred_year, accident_class;

-- 15. 各縣市事故件數與平均傷亡
SELECT county, COUNT(*) AS accidents,
       ROUND(AVG(death_count + injury_count), 3) AS avg_casualty
FROM open_traffic_accidents
WHERE county IS NOT NULL
GROUP BY county
ORDER BY accidents DESC;

-- 16. 每日各時段事故分布
SELECT occurred_hour, COUNT(*) AS accidents
FROM open_traffic_accidents
GROUP BY occurred_hour
ORDER BY occurred_hour;

-- 17. 主要肇因前 10 名
SELECT primary_cause, COUNT(*) AS accidents
FROM open_traffic_accidents
WHERE primary_cause IS NOT NULL
GROUP BY primary_cause
ORDER BY accidents DESC
LIMIT 10;

-- 18. 各匯入批次報告（JOIN 驗證寫入筆數與實際筆數一致）
SELECT b.batch_id, b.dataset_name, b.license_name, b.rows_read, b.rows_inserted,
       b.rows_duplicate, b.rows_rejected, COUNT(a.accident_id) AS actual_rows, b.status
FROM data_import_batches b
LEFT JOIN open_traffic_accidents a ON a.batch_id = b.batch_id
GROUP BY b.batch_id
ORDER BY b.batch_id;

-- 19. 確認無重複資料（應回傳 0 列）
SELECT record_hash, COUNT(*) FROM open_traffic_accidents
GROUP BY record_hash HAVING COUNT(*) > 1;

-- ===============================================================
-- Transaction 範例（後端以 @Transactional 實作同等邏輯）
-- ===============================================================

-- 20. 指認兇手並計分：寫入指認、更新進度需一起成功或一起失敗
START TRANSACTION;

  SELECT p.progress_id, p.status
    FROM user_case_progress p
   WHERE p.progress_id = @progress_id AND p.user_id = @user_id
   FOR UPDATE;                                   -- 鎖定，避免重複指認

  SET @is_correct = EXISTS (
        SELECT 1 FROM case_solutions sol
        JOIN user_case_progress p ON p.case_id = sol.case_id
        WHERE p.progress_id = @progress_id
          AND sol.murderer_case_suspect_id = @accused_case_suspect_id);

  -- 分數 = 基本分 + 關鍵證據分 - 提示扣分 - 錯誤指認扣分（實際公式於後端 ScoringService）
  SET @score = IF(@is_correct, 500 +
        (SELECT COALESCE(SUM(ce.points),0)
           FROM user_evidence ue
           JOIN case_evidence ce ON ce.case_evidence_id = ue.case_evidence_id
          WHERE ue.progress_id = @progress_id AND ce.is_key_evidence)
        - 50 * (SELECT hints_used FROM user_case_progress WHERE progress_id = @progress_id), 0);

  INSERT INTO accusations (progress_id, accused_case_suspect_id, reasoning, is_correct, score_awarded)
  VALUES (@progress_id, @accused_case_suspect_id, @reasoning, @is_correct, GREATEST(@score,0));

  UPDATE user_case_progress
     SET attempts = attempts + 1,
         status = IF(@is_correct, 'SOLVED', status),
         score = IF(@is_correct, GREATEST(@score,0), score),
         completed_at = IF(@is_correct, NOW(), completed_at)
   WHERE progress_id = @progress_id;

  INSERT INTO investigation_logs (progress_id, action_type, case_suspect_id, detail)
  VALUES (@progress_id, 'ACCUSE', @accused_case_suspect_id, IF(@is_correct,'correct','wrong'));

COMMIT;
-- 發生錯誤時由後端執行 ROLLBACK
