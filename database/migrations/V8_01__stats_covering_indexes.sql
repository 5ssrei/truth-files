-- Phase 8（2026-12-15）：統計查詢改用覆蓋索引。
-- 已建立的資料庫執行本檔即可；新資料庫直接用 schema.sql（已包含）。
-- 原因：queries.sql #14（1.7 秒）、#15（9.8 秒）需回表讀取 death_count／injury_count，
--       40 萬筆資料超過 InnoDB 預設 128MB buffer pool，大量隨機讀取。
ALTER TABLE open_traffic_accidents
  DROP INDEX idx_oa_year_class,
  ADD INDEX idx_oa_year_class (occurred_year, accident_class, death_count, injury_count),
  DROP INDEX idx_oa_county_year,
  ADD INDEX idx_oa_county_year (county, occurred_year, death_count, injury_count),
  ALGORITHM=INPLACE, LOCK=NONE;
ANALYZE TABLE open_traffic_accidents;
