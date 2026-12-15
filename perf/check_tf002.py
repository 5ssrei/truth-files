"""
TF-002 劇情與真實資料一致性檢查（重新匯入資料後執行一次）。

依 case_data_checks.query_spec 的條件直接用 SQL 算出 3 題答案（和後端同樣的算法），確認：
- 立誠顧問報告的說法與資料相符（約 1.5 萬件、約一成、分心駕駛居首）
- 宗翰數據報告的說法與資料不符（超過 6 萬件、三成以上、酒駕居首）
- 每題的計算時間 < 500 ms，答案都是遠大於遮蔽門檻的彙總數字
用法：python perf/check_tf002.py
"""
import json
import sys
import time

from common import db

DIM_SQL = {"PRIMARY_CAUSE": "primary_cause", "COUNTY": "county", "WEATHER": "weather", "HOUR": "occurred_hour"}


def where(f):
    c, p = [], []
    for key, col in (("year", "occurred_year"), ("accidentClass", "accident_class"), ("county", "county"),
                     ("weather", "weather"), ("roadType", "road_type"), ("accidentType", "accident_type"),
                     ("primaryCause", "primary_cause")):
        if f.get(key) is not None:
            c.append(f"{col} = %s"), p.append(f[key])
    if f.get("month") is not None:
        c.append("MONTH(occurred_at) = %s"), p.append(f["month"])
    if f.get("hourFrom") is not None or f.get("hourTo") is not None:
        c.append("occurred_hour BETWEEN %s AND %s"), p.extend([f.get("hourFrom", 0), f.get("hourTo", 23)])
    return (" WHERE " + " AND ".join(c)) if c else "", p


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    conn = db()
    results, ok = [], True
    with conn.cursor() as cur:
        cur.execute("""SELECT d.check_order, d.title, d.answer_type, CAST(d.query_spec AS CHAR)
                       FROM case_data_checks d JOIN cases c ON c.case_id = d.case_id
                       WHERE c.case_code = 'TF-002' ORDER BY d.check_order""")
        checks = cur.fetchall()
        if len(checks) != 3:
            print(f"找不到 TF-002 的 3 題查證（目前 {len(checks)} 題）")
            return 2
        for order, title, atype, spec_json in checks:
            spec = json.loads(spec_json)
            t0 = time.perf_counter()
            w, p = where(spec["filter"])
            if spec["measure"] == "COUNT":
                cur.execute("SELECT COUNT(*) FROM open_traffic_accidents" + w, p)
                n = cur.fetchone()[0]
                answer, size = f"{n:,} 件", n
                story = 10_000 <= n <= 20_000 and n < 60_000  # 立誠：約 1.5 萬；宗翰：超過 6 萬
            elif spec["measure"] == "SHARE":
                cur.execute("SELECT COUNT(*) FROM open_traffic_accidents" + w, p)
                part = cur.fetchone()[0]
                bw, bp = where(spec["base"])
                cur.execute("SELECT COUNT(*) FROM open_traffic_accidents" + bw, bp)
                whole = cur.fetchone()[0]
                pct = round(part * 100 / whole, 1)
                answer, size = f"{pct}%（{part:,}／{whole:,}）", part
                story = 5 <= pct < 15 and pct < 30  # 立誠：約一成；宗翰：三成以上
            else:
                col = DIM_SQL[spec["groupBy"]]
                cur.execute(f"SELECT {col}, COUNT(*) n FROM open_traffic_accidents{w} GROUP BY {col} ORDER BY n DESC LIMIT 5", p)
                rows = cur.fetchall()
                top = [r for r in rows if r[1] == rows[0][1]]
                answer, size = "、".join(r[0] for r in top) + f"（{rows[0][1]} 件）", rows[0][1]
                story = all("分心" in r[0] for r in top) and not any("酒" in r[0] for r in top)
            ms = (time.perf_counter() - t0) * 1000
            fast = ms < 500
            ok &= story and fast and size >= 3
            results.append((order, title, answer, story, ms, fast))
    conn.close()

    for order, title, answer, story, ms, fast in results:
        print(f"第 {order} 題 {title}：{answer}；劇情{'成立' if story else '不成立！'}；計算 {ms:.0f} ms{'' if fast else '（超過 500 ms）'}")
    print("\n結論：" + ("TF-002 的劇情與目前資料一致。" if ok else "有題目與劇情或效能不符，請檢查後修改案件文字。"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
