"""
統計查詢效能測試（Phase 8）：對 queries.sql #13–#17 執行 EXPLAIN ANALYZE 並計時。

用法（專案根目錄）：python perf/sql_benchmark.py [--runs 5] [--out perf/results/sql_xxx.md]
連線設定讀取 .env（與 data-pipeline 相同），不印出密碼。
"""
import argparse
import re
import statistics
import sys
import time
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "data-pipeline"))
import import_traffic as it  # noqa: E402  共用 .env 讀取與連線

QUERY_NUMBERS = [13, 14, 15, 16, 17]
LIMIT_MS = 500


def load_queries(numbers):
    text = (ROOT / "database" / "queries.sql").read_text(encoding="utf-8")
    out = {}
    for n in numbers:
        m = re.search(rf"^-- {n}\. (.+?)$\n(.*?)(?=^-- (?:\d+\.|=)|\Z)", text, re.S | re.M)
        if not m:
            raise ValueError(f"queries.sql 找不到第 {n} 題")
        sql = "\n".join(l for l in m.group(2).splitlines() if l.strip() and not l.strip().startswith("--"))
        out[n] = (m.group(1).strip(), sql.strip().rstrip(";"))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=5)
    ap.add_argument("--out", default=None)
    args = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")

    conn = it.connect(it.load_env(ROOT / ".env"))
    lines = [f"# 統計查詢效能（{datetime.now():%Y-%m-%d %H:%M:%S}）", ""]
    with conn.cursor() as cur:
        cur.execute("SELECT COUNT(*), VERSION() FROM open_traffic_accidents")
        total, version = cur.fetchone()
        lines += [f"- 資料筆數：{total:,}；MySQL {version}；每題執行 {args.runs} 次取中位數（另有 1 次暖機）", "",
                  "| 題號 | 說明 | 中位數 ms | 最慢 ms | 標準 | 結果 |", "|---|---|---:|---:|---:|---|"]
        details = []
        for n, (title, sql) in load_queries(QUERY_NUMBERS).items():
            cur.execute(sql); cur.fetchall()  # 暖機
            times = []
            for _ in range(args.runs):
                t0 = time.perf_counter()
                cur.execute(sql)
                cur.fetchall()
                times.append((time.perf_counter() - t0) * 1000)
            med, worst = statistics.median(times), max(times)
            ok = "通過" if med < LIMIT_MS else "未通過"
            lines.append(f"| #{n} | {title} | {med:.0f} | {worst:.0f} | < {LIMIT_MS} | {ok} |")
            cur.execute("EXPLAIN ANALYZE " + sql)
            plan = "\n".join(r[0] for r in cur.fetchall())
            cur.execute("EXPLAIN FORMAT=TRADITIONAL " + sql)
            cols = [d[0] for d in cur.description]
            trad = [dict(zip(cols, r)) for r in cur.fetchall()]
            details.append((n, title, sql, plan, trad))
            print(f"#{n} {title}: 中位數 {med:.0f} ms、最慢 {worst:.0f} ms → {ok}")
    conn.close()

    lines += ["", "## 執行計畫", ""]
    for n, title, sql, plan, trad in details:
        lines += [f"### #{n} {title}", "", "```sql", sql, "```", "",
                  "| table | type | key | rows | Extra |", "|---|---|---|---:|---|"]
        for r in trad:
            lines.append(f"| {r.get('table')} | {r.get('type')} | {r.get('key')} | {r.get('rows')} | {r.get('Extra')} |")
        lines += ["", "```", plan, "```", ""]
    out = (ROOT / args.out) if args.out else ROOT / "perf" / "results" / f"sql_{datetime.now():%Y%m%d_%H%M%S}.md"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"報告：{out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
