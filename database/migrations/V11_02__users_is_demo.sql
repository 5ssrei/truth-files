-- Phase 11（2026-12-20）：標記排行榜示範玩家。已建立的資料庫執行本檔；新資料庫直接用 schema.sql（已包含）。
ALTER TABLE users
  ADD COLUMN is_demo BOOLEAN NOT NULL DEFAULT FALSE
    COMMENT 'TRUE＝示範玩家（database/demo_leaderboard.sql 建立，不是真人，無法登入）' AFTER role;
