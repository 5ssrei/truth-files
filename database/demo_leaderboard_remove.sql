-- Truth Files – 移除排行榜示範資料（deploy\demo-data.ps1 -Remove）
-- 只刪除 is_demo = TRUE 的帳號；進度、證據、指認與紀錄以 ON DELETE CASCADE 一併刪除。真實玩家不受影響。
DELETE FROM users WHERE is_demo = TRUE;
