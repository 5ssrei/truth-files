# 統計查詢效能（2026-12-15 16:36:20）

- 資料筆數：403,393；MySQL 8.4.13；每題執行 5 次取中位數（另有 1 次暖機）

| 題號 | 說明 | 中位數 ms | 最慢 ms | 標準 | 結果 |
|---|---|---:|---:|---:|---|
| #13 | 匯入筆數驗證（需 >= 200000） | 49 | 54 | < 500 | 通過 |
| #14 | 各年度 A1 / A2 件數、死亡、受傷 | 1722 | 1739 | < 500 | 未通過 |
| #15 | 各縣市事故件數與平均傷亡 | 9834 | 10328 | < 500 | 未通過 |
| #16 | 每日各時段事故分布 | 52 | 57 | < 500 | 通過 |
| #17 | 主要肇因前 10 名 | 181 | 184 | < 500 | 通過 |

## 執行計畫

### #13 匯入筆數驗證（需 >= 200000）

```sql
SELECT COUNT(*) AS total_rows, MIN(occurred_at) AS earliest, MAX(occurred_at) AS latest
FROM open_traffic_accidents
```

| table | type | key | rows | Extra |
|---|---|---|---:|---|
| open_traffic_accidents | index | idx_oa_time | 393463 | Using index |

```
-> Count rows in open_traffic_accidents  (actual time=49..49 rows=1 loops=1)

```

### #14 各年度 A1 / A2 件數、死亡、受傷

```sql
SELECT occurred_year, accident_class, COUNT(*) AS accidents,
       SUM(death_count) AS deaths, SUM(injury_count) AS injuries
FROM open_traffic_accidents
GROUP BY occurred_year, accident_class
ORDER BY occurred_year, accident_class
```

| table | type | key | rows | Extra |
|---|---|---|---:|---|
| open_traffic_accidents | index | idx_oa_year_class | 393463 | None |

```
-> Group aggregate: count(0), sum(open_traffic_accidents.death_count), sum(open_traffic_accidents.injury_count)  (cost=80816 rows=1) (actual time=12.4..1842 rows=2 loops=1)
    -> Index scan on open_traffic_accidents using idx_oa_year_class  (cost=41469 rows=393463) (actual time=8.24..1777 rows=403393 loops=1)

```

### #15 各縣市事故件數與平均傷亡

```sql
SELECT county, COUNT(*) AS accidents,
       ROUND(AVG(death_count + injury_count), 3) AS avg_casualty
FROM open_traffic_accidents
WHERE county IS NOT NULL
GROUP BY county
ORDER BY accidents DESC
```

| table | type | key | rows | Extra |
|---|---|---|---:|---|
| open_traffic_accidents | index | idx_oa_county_year | 393463 | Using where; Using temporary; Using filesort |

```
-> Sort: accidents DESC  (actual time=9835..9835 rows=22 loops=1)
    -> Stream results  (cost=61142 rows=21) (actual time=262..9835 rows=22 loops=1)
        -> Group aggregate: avg((open_traffic_accidents.death_count + open_traffic_accidents.injury_count)), count(0)  (cost=61142 rows=21) (actual time=262..9835 rows=22 loops=1)
            -> Filter: (open_traffic_accidents.county is not null)  (cost=41469 rows=196731) (actual time=0.798..9745 rows=403393 loops=1)
                -> Index scan on open_traffic_accidents using idx_oa_county_year  (cost=41469 rows=393463) (actual time=0.796..9714 rows=403393 loops=1)

```

### #16 每日各時段事故分布

```sql
SELECT occurred_hour, COUNT(*) AS accidents
FROM open_traffic_accidents
GROUP BY occurred_hour
ORDER BY occurred_hour
```

| table | type | key | rows | Extra |
|---|---|---|---:|---|
| open_traffic_accidents | index | idx_oa_hour | 393463 | Using index |

```
-> Group aggregate: count(0)  (cost=80816 rows=23) (actual time=0.7..73.1 rows=24 loops=1)
    -> Covering index scan on open_traffic_accidents using idx_oa_hour  (cost=41469 rows=393463) (actual time=0.0301..54.8 rows=403393 loops=1)

```

### #17 主要肇因前 10 名

```sql
SELECT primary_cause, COUNT(*) AS accidents
FROM open_traffic_accidents
WHERE primary_cause IS NOT NULL
GROUP BY primary_cause
ORDER BY accidents DESC
LIMIT 10
```

| table | type | key | rows | Extra |
|---|---|---|---:|---|
| open_traffic_accidents | range | idx_oa_cause | 196731 | Using where; Using index; Using temporary; Using filesort |

```
-> Limit: 10 row(s)  (actual time=344..344 rows=10 loops=1)
    -> Sort: accidents DESC, limit input to 10 row(s) per chunk  (actual time=344..344 rows=10 loops=1)
        -> Stream results  (cost=61913 rows=96) (actual time=0.136..344 rows=112 loops=1)
            -> Group aggregate: count(0)  (cost=61913 rows=96) (actual time=0.131..344 rows=112 loops=1)
                -> Filter: (open_traffic_accidents.primary_cause is not null)  (cost=42240 rows=196731) (actual time=0.108..166 rows=403393 loops=1)
                    -> Covering index range scan on open_traffic_accidents using idx_oa_cause over (NULL < primary_cause)  (cost=42240 rows=196731) (actual time=0.0306..131 rows=403393 loops=1)

```

