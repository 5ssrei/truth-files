# 統計查詢效能（2026-12-15 16:38:17）

- 資料筆數：403,393；MySQL 8.4.13；每題執行 5 次取中位數（另有 1 次暖機）

| 題號 | 說明 | 中位數 ms | 最慢 ms | 標準 | 結果 |
|---|---|---:|---:|---:|---|
| #13 | 匯入筆數驗證（需 >= 200000） | 48 | 52 | < 500 | 通過 |
| #14 | 各年度 A1 / A2 件數、死亡、受傷 | 121 | 129 | < 500 | 通過 |
| #15 | 各縣市事故件數與平均傷亡 | 138 | 141 | < 500 | 通過 |
| #16 | 每日各時段事故分布 | 52 | 54 | < 500 | 通過 |
| #17 | 主要肇因前 10 名 | 173 | 179 | < 500 | 通過 |

## 執行計畫

### #13 匯入筆數驗證（需 >= 200000）

```sql
SELECT COUNT(*) AS total_rows, MIN(occurred_at) AS earliest, MAX(occurred_at) AS latest
FROM open_traffic_accidents
```

| table | type | key | rows | Extra |
|---|---|---|---:|---|
| open_traffic_accidents | index | idx_oa_time | 392145 | Using index |

```
-> Count rows in open_traffic_accidents  (actual time=46.4..46.4 rows=1 loops=1)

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
| open_traffic_accidents | index | idx_oa_year_class | 392145 | Using index |

```
-> Group aggregate: count(0), sum(open_traffic_accidents.death_count), sum(open_traffic_accidents.injury_count)  (cost=80568 rows=1) (actual time=0.676..129 rows=2 loops=1)
    -> Covering index scan on open_traffic_accidents using idx_oa_year_class  (cost=41354 rows=392145) (actual time=0.054..79 rows=403393 loops=1)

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
| open_traffic_accidents | range | idx_oa_county_year | 196072 | Using where; Using index; Using temporary; Using filesort |

```
-> Sort: accidents DESC  (actual time=175..175 rows=22 loops=1)
    -> Stream results  (cost=61154 rows=20) (actual time=5.53..175 rows=22 loops=1)
        -> Group aggregate: avg((open_traffic_accidents.death_count + open_traffic_accidents.injury_count)), count(0)  (cost=61154 rows=20) (actual time=5.52..175 rows=22 loops=1)
            -> Filter: (open_traffic_accidents.county is not null)  (cost=41547 rows=196072) (actual time=0.0271..106 rows=403393 loops=1)
                -> Covering index range scan on open_traffic_accidents using idx_oa_county_year over (NULL < county)  (cost=41547 rows=196072) (actual time=0.0262..82 rows=403393 loops=1)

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
| open_traffic_accidents | index | idx_oa_hour | 392145 | Using index |

```
-> Group aggregate: count(0)  (cost=80568 rows=23) (actual time=1..81 rows=24 loops=1)
    -> Covering index scan on open_traffic_accidents using idx_oa_hour  (cost=41354 rows=392145) (actual time=0.0352..61.7 rows=403393 loops=1)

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
| open_traffic_accidents | range | idx_oa_cause | 196072 | Using where; Using index; Using temporary; Using filesort |

```
-> Limit: 10 row(s)  (actual time=196..196 rows=10 loops=1)
    -> Sort: accidents DESC, limit input to 10 row(s) per chunk  (actual time=196..196 rows=10 loops=1)
        -> Stream results  (cost=61705 rows=105) (actual time=0.0384..196 rows=112 loops=1)
            -> Group aggregate: count(0)  (cost=61705 rows=105) (actual time=0.0342..196 rows=112 loops=1)
                -> Filter: (open_traffic_accidents.primary_cause is not null)  (cost=42098 rows=196072) (actual time=0.0197..87 rows=403393 loops=1)
                    -> Covering index range scan on open_traffic_accidents using idx_oa_cause over (NULL < primary_cause)  (cost=42098 rows=196072) (actual time=0.018..64.1 rows=403393 loops=1)

```

