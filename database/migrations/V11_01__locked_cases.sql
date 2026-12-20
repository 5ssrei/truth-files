-- Phase 11（2026-12-20）：封存檔案（只顯示、不能玩）。已建立的資料庫執行本檔；新資料庫直接用 schema.sql（已包含）。
ALTER TABLE cases
  MODIFY status ENUM('DRAFT','PUBLISHED','ARCHIVED','LOCKED') NOT NULL DEFAULT 'DRAFT'
    COMMENT 'LOCKED＝封存檔案：列表只顯示公開資訊，不能開案';
